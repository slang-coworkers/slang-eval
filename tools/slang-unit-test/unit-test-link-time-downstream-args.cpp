// unit-test-link-time-downstream-args.cpp

#include "core/slang-memory-file-system.h"
#include "slang-com-ptr.h"
#include "slang.h"
#include "unit-test/slang-unit-test.h"

#include <string.h>

using namespace Slang;

// Downstream arguments may be given on the session, on a target and at link time through
// `linkWithOptions`. The arguments that reach a tool are those of every level, lowest level
// first. Most of these tests observe the composed list without running the tool: SPIR-V debug
// info records the descriptive command line of each entry point, with one `-X<tool> <arg>` pair
// per stored argument. The arguments name `nvrtc`, which a SPIR-V compile never invokes.

static const char* kShader = R"(
RWStructuredBuffer<uint> output;

[shader("compute")]
[numthreads(1, 1, 1)]
void computeMain(uint3 id : SV_DispatchThreadID)
{
    output[id.x] = id.x + 1;
}
)";

static slang::CompilerOptionEntry makeDownstreamArgs(const char* tool, const char* args)
{
    slang::CompilerOptionEntry entry = {};
    entry.name = slang::CompilerOptionName::DownstreamArgs;
    entry.value.kind = slang::CompilerOptionValueKind::String;
    entry.value.stringValue0 = tool;
    entry.value.stringValue1 = args;
    return entry;
}

static slang::CompilerOptionEntry makeIntOption(slang::CompilerOptionName name, int value)
{
    slang::CompilerOptionEntry entry = {};
    entry.name = name;
    entry.value.kind = slang::CompilerOptionValueKind::Int;
    entry.value.intValue0 = value;
    return entry;
}

// Compile `computeMain` from kShader for a session with a single target of `format`, link it with
// `linkOptions` through `linkWithOptions`, and return the emitted code as text.
static SlangResult compileLinked(
    slang::IGlobalSession* globalSession,
    SlangCompileTarget format,
    const List<slang::CompilerOptionEntry>& targetOptions,
    const List<slang::CompilerOptionEntry>& sessionOptions,
    const List<slang::CompilerOptionEntry>& linkOptions,
    String& outCode)
{
    slang::TargetDesc targetDesc = {};
    targetDesc.format = format;
    targetDesc.compilerOptionEntries = targetOptions.getBuffer();
    targetDesc.compilerOptionEntryCount = uint32_t(targetOptions.getCount());

    slang::SessionDesc sessionDesc = {};
    sessionDesc.targets = &targetDesc;
    sessionDesc.targetCount = 1;
    sessionDesc.compilerOptionEntries = sessionOptions.getBuffer();
    sessionDesc.compilerOptionEntryCount = uint32_t(sessionOptions.getCount());

    ComPtr<slang::ISession> session;
    SLANG_RETURN_ON_FAIL(globalSession->createSession(sessionDesc, session.writeRef()));

    ComPtr<slang::IBlob> diagnostics;
    ComPtr<slang::IModule> module;
    module = session->loadModuleFromSourceString(
        "linkTimeDownstreamArgs",
        "link-time-downstream-args.slang",
        kShader,
        diagnostics.writeRef());
    if (!module)
        return SLANG_FAIL;

    ComPtr<slang::IEntryPoint> entryPoint;
    SLANG_RETURN_ON_FAIL(module->findAndCheckEntryPoint(
        "computeMain",
        SLANG_STAGE_COMPUTE,
        entryPoint.writeRef(),
        diagnostics.writeRef()));

    slang::IComponentType* components[] = {module.get(), entryPoint.get()};
    ComPtr<slang::IComponentType> composite;
    SLANG_RETURN_ON_FAIL(session->createCompositeComponentType(
        components,
        SLANG_COUNT_OF(components),
        composite.writeRef(),
        diagnostics.writeRef()));

    ComPtr<slang::IComponentType> linked;
    SLANG_RETURN_ON_FAIL(composite->linkWithOptions(
        linked.writeRef(),
        uint32_t(linkOptions.getCount()),
        linkOptions.getBuffer(),
        diagnostics.writeRef()));

    ComPtr<slang::IBlob> code;
    SLANG_RETURN_ON_FAIL(linked->getEntryPointCode(0, 0, code.writeRef(), diagnostics.writeRef()));
    outCode = String(
        (const char*)code->getBufferPointer(),
        (const char*)code->getBufferPointer() + code->getBufferSize());
    return SLANG_OK;
}

// Return the descriptive command line that SPIR-V debug info records for `computeMain`, or an
// empty string when the compile fails or records none.
static String getDebugCommandLine(
    slang::IGlobalSession* globalSession,
    const List<slang::CompilerOptionEntry>& targetDownstreamArgs,
    const List<slang::CompilerOptionEntry>& sessionOptions,
    const List<slang::CompilerOptionEntry>& linkOptions)
{
    List<slang::CompilerOptionEntry> targetOptions = targetDownstreamArgs;
    targetOptions.add(makeIntOption(
        slang::CompilerOptionName::DebugInformation,
        SLANG_DEBUG_INFO_LEVEL_STANDARD));

    String code;
    if (SLANG_FAILED(compileLinked(
            globalSession,
            SLANG_SPIRV_ASM,
            targetOptions,
            sessionOptions,
            linkOptions,
            code)))
        return String();

    auto text = code.getUnownedSlice();
    auto begin = text.indexOf(toSlice("OpString \"-target spirv"));
    if (begin == -1)
        return String();
    auto line = text.tail(begin);
    auto end = line.indexOf('\n');
    return end == -1 ? String(line) : String(line.head(end));
}

// Return true if `commandLine` records exactly `count` `-Xnvrtc` arguments and they read as
// `expected`, so an argument dropped, repeated or reordered across levels is caught.
static bool hasExactlyNVRTCArgs(const String& commandLine, const char* expected, Index count)
{
    auto text = commandLine.getUnownedSlice();
    if (text.indexOf(UnownedStringSlice(expected)) == -1)
        return false;

    Index found = 0;
    const auto flag = toSlice("-Xnvrtc ");
    for (auto pos = text.indexOf(flag); pos != -1; pos = text.indexOf(flag))
    {
        found++;
        text = text.tail(pos + flag.getLength());
    }
    return found == count;
}

SLANG_UNIT_TEST(linkTimeDownstreamArgsKeepSessionArgs)
{
    slang::IGlobalSession* globalSession = unitTestContext->slangGlobalSession;

    // A link-time argument for a tool keeps the session's arguments for the same tool.
    auto commandLine = getDebugCommandLine(
        globalSession,
        {},
        {makeDownstreamArgs("nvrtc", "--gpu-architecture=compute_86")},
        {makeDownstreamArgs("nvrtc", "--fmad=false")});
    SLANG_CHECK(hasExactlyNVRTCArgs(
        commandLine,
        "-Xnvrtc --gpu-architecture=compute_86 -Xnvrtc --fmad=false",
        2));

    // With only an unrelated link-time option, the session's arguments are recorded exactly once
    // even though the module and the target are both created from the session.
    commandLine = getDebugCommandLine(
        globalSession,
        {},
        {makeDownstreamArgs("nvrtc", "--gpu-architecture=compute_86")},
        {makeIntOption(slang::CompilerOptionName::Optimization, SLANG_OPTIMIZATION_LEVEL_DEFAULT)});
    SLANG_CHECK(hasExactlyNVRTCArgs(commandLine, "-Xnvrtc --gpu-architecture=compute_86", 1));
}

SLANG_UNIT_TEST(linkTimeDownstreamArgsComposeAllLevels)
{
    slang::IGlobalSession* globalSession = unitTestContext->slangGlobalSession;

    // A target's arguments are kept alongside link-time arguments for the same tool.
    auto commandLine = getDebugCommandLine(
        globalSession,
        {makeDownstreamArgs("nvrtc", "-DTARGET")},
        {},
        {makeDownstreamArgs("nvrtc", "-DLINK")});
    SLANG_CHECK(hasExactlyNVRTCArgs(commandLine, "-Xnvrtc -DTARGET -Xnvrtc -DLINK", 2));

    // The three levels compose lowest level first: session, then target, then link time.
    commandLine = getDebugCommandLine(
        globalSession,
        {makeDownstreamArgs("nvrtc", "-DTARGET")},
        {makeDownstreamArgs("nvrtc", "-DSESSION")},
        {makeDownstreamArgs("nvrtc", "-DLINK")});
    SLANG_CHECK(
        hasExactlyNVRTCArgs(commandLine, "-Xnvrtc -DSESSION -Xnvrtc -DTARGET -Xnvrtc -DLINK", 3));

    // An option given one token per entry keeps every token of every level, including tokens that
    // repeat across levels.
    commandLine = getDebugCommandLine(
        globalSession,
        {},
        {makeDownstreamArgs("nvrtc", "-D"), makeDownstreamArgs("nvrtc", "SESSION")},
        {makeDownstreamArgs("nvrtc", "-D"), makeDownstreamArgs("nvrtc", "LINK")});
    SLANG_CHECK(
        hasExactlyNVRTCArgs(commandLine, "-Xnvrtc -D -Xnvrtc SESSION -Xnvrtc -D -Xnvrtc LINK", 4));
}

// Compile to PTX through NVRTC with a session argument that selects compute_86, a target
// capability that alone would select sm_80, and an unrelated link-time NVRTC argument. NVRTC
// compiles to PTX without a GPU, so the test only needs a loadable NVRTC.
SLANG_UNIT_TEST(linkTimeDownstreamArgsKeepSessionNVRTCArchitecture)
{
    slang::IGlobalSession* globalSession = unitTestContext->slangGlobalSession;

    if (SLANG_FAILED(globalSession->checkPassThroughSupport(SLANG_PASS_THROUGH_NVRTC)))
    {
        SLANG_IGNORE_TEST;
    }

    String ptx;
    SLANG_CHECK_ABORT(SLANG_SUCCEEDED(compileLinked(
        globalSession,
        SLANG_PTX,
        {makeIntOption(
            slang::CompilerOptionName::Capability,
            globalSession->findCapability("_cuda_sm_8_0"))},
        {makeDownstreamArgs("nvrtc", "--gpu-architecture=compute_86")},
        {makeDownstreamArgs("nvrtc", "--fmad=false")},
        ptx)));
    SLANG_CHECK(ptx.indexOf(".target sm_86\n") != -1);
}

// A module keeps only its own options, without the session's downstream arguments, yet its digest
// must still match the one `isBinaryModuleUpToDate` recomputes from the session's options.
// Otherwise a session with downstream arguments would never accept its own serialized modules.
SLANG_UNIT_TEST(sessionDownstreamArgsKeepBinaryModuleUpToDate)
{
    slang::IGlobalSession* globalSession = unitTestContext->slangGlobalSession;

    ComPtr<ISlangFileSystemExt> fileSystem = ComPtr<ISlangFileSystemExt>(new MemoryFileSystem());
    static_cast<MemoryFileSystem*>(fileSystem.get())
        ->saveFile("downstream-args-module.slang", kShader, strlen(kShader));

    slang::TargetDesc targetDesc = {};
    targetDesc.format = SLANG_SPIRV;

    auto sessionArgs = makeDownstreamArgs("nvrtc", "--gpu-architecture=compute_86");
    slang::SessionDesc sessionDesc = {};
    sessionDesc.targets = &targetDesc;
    sessionDesc.targetCount = 1;
    sessionDesc.compilerOptionEntries = &sessionArgs;
    sessionDesc.compilerOptionEntryCount = 1;
    sessionDesc.fileSystem = fileSystem;

    ComPtr<slang::ISession> session;
    SLANG_CHECK_ABORT(
        SLANG_SUCCEEDED(globalSession->createSession(sessionDesc, session.writeRef())));

    ComPtr<slang::IBlob> diagnostics;
    auto module = session->loadModule("downstream-args-module", diagnostics.writeRef());
    SLANG_CHECK_ABORT(module != nullptr);

    ComPtr<slang::IBlob> serialized;
    SLANG_CHECK_ABORT(SLANG_SUCCEEDED(module->serialize(serialized.writeRef())));
    SLANG_CHECK(session->isBinaryModuleUpToDate("downstream-args-module.slang", serialized));
}

// A module without entry points is compiled as a program of its own, so its options feed the target
// program directly. The session's NVRTC architecture must still reach NVRTC once: a repeated
// architecture option is an error for some NVRTC versions and a warning for others.
SLANG_UNIT_TEST(sessionDownstreamArgsReachModuleProgramOnce)
{
    slang::IGlobalSession* globalSession = unitTestContext->slangGlobalSession;

    if (SLANG_FAILED(globalSession->checkPassThroughSupport(SLANG_PASS_THROUGH_NVRTC)))
    {
        SLANG_IGNORE_TEST;
    }

    slang::TargetDesc targetDesc = {};
    targetDesc.format = SLANG_PTX;

    auto sessionArgs = makeDownstreamArgs("nvrtc", "--gpu-architecture=compute_86");
    slang::SessionDesc sessionDesc = {};
    sessionDesc.targets = &targetDesc;
    sessionDesc.targetCount = 1;
    sessionDesc.compilerOptionEntries = &sessionArgs;
    sessionDesc.compilerOptionEntryCount = 1;

    ComPtr<slang::ISession> session;
    SLANG_CHECK_ABORT(
        SLANG_SUCCEEDED(globalSession->createSession(sessionDesc, session.writeRef())));

    ComPtr<slang::IBlob> diagnostics;
    ComPtr<slang::IModule> module;
    module = session->loadModuleFromSourceString(
        "downstreamArgsLibrary",
        "downstream-args-library.slang",
        "[CudaDeviceExport] export int addOne(int x) { return x + 1; }",
        diagnostics.writeRef());
    SLANG_CHECK_ABORT(module != nullptr);

    ComPtr<slang::IBlob> code;
    SLANG_CHECK_ABORT(
        SLANG_SUCCEEDED(module->getTargetCode(0, code.writeRef(), diagnostics.writeRef())));
    String ptx = String(
        (const char*)code->getBufferPointer(),
        (const char*)code->getBufferPointer() + code->getBufferSize());
    SLANG_CHECK(ptx.indexOf(".target sm_86\n") != -1);

    if (diagnostics)
    {
        auto text = UnownedStringSlice(
            (const char*)diagnostics->getBufferPointer(),
            diagnostics->getBufferSize());
        SLANG_CHECK(text.indexOf(toSlice("-arch")) == -1);
    }
}
