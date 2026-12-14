// unit-test-coverage-cpu-runtime.cpp

#include "core/slang-list.h"
#include "core/slang-string.h"
#include "slang-com-ptr.h"
#include "slang.h"
#include "unit-test/slang-unit-test.h"

#include <stdint.h>
#include <stdio.h>
#include <string.h>

using namespace Slang;

// End-to-end runtime test for the CPU shader-coverage path.
//
// The compile-time contract (metadata shape, atomic helper selection,
// GlobalParams packing) is covered by `unit-test-coverage-tracing-metadata.cpp`
// and the filecheck tests under `tests/language-feature/coverage/`. What none
// of those verify is that a host following the documented CPU binding recipe
// actually observes correct execution counts. This test closes that gap:
//
//   1. compile a compute shader with `-trace-coverage` for
//      `SLANG_SHADER_HOST_CALLABLE`,
//   2. discover the hidden `__slang_coverage` buffer through
//      `ISyntheticResourceMetadata`'s CPU uniform-marshaling contract
//      (`uniformOffset` / `uniformStride`),
//   3. write a host-allocated counter buffer view into the global-params
//      payload at that offset,
//   4. invoke the kernel in-process through `getEntryPointHostCallable`,
//   5. validate the counter values against the exact execution counts the
//      dispatch must produce (including a zero count for an unreached
//      branch), for both the default uint64 and opt-down uint32 counter
//      widths.
//
// `coverageBranchExpressionCpuRuntimeDispatch` runs the same dispatch recipe
// under `-trace-branch-coverage` and checks the exact true/false arm counts
// of the expression branch sites: a scalar `?:` condition, the left operand
// of short-circuiting `&&` / `||`, and a mixed `&&`/`||` chain.

namespace
{

// The kernel ABI for CPU compute entry points, as declared in
// `prelude/slang-cpp-types.h`: the generated function takes the group-ID
// range to execute, a pointer to entry-point uniform params, and a pointer
// to the global-params payload. Redeclared locally because the prelude
// header is not consumable outside generated code.
struct CpuUInt3
{
    uint32_t x = 0;
    uint32_t y = 0;
    uint32_t z = 0;
};

struct CpuComputeVaryingInput
{
    CpuUInt3 startGroupID;
    CpuUInt3 endGroupID;
};

typedef void (*CpuComputeFunc)(
    CpuComputeVaryingInput* varyingInput,
    void* entryPointParams,
    void* globalParams);

// The CPU representation of a (RW)StructuredBuffer<T> parameter, as declared
// in `prelude/slang-cpp-types.h`: a data pointer followed by an element
// count. This is the value a host must store at `uniformOffset` inside the
// global-params payload to bind the coverage counter buffer.
struct CpuStructuredBufferView
{
    void* data = nullptr;
    size_t count = 0;
};

// Every line we assert on holds exactly one statement, so one coverage
// counter maps to one source line and the expected counts below are exact.
static const char* const kShaderSource = R"(
RWStructuredBuffer<uint> outputBuffer;

[shader("compute")]
[numthreads(4, 1, 1)]
void computeMain(uint3 tid : SV_DispatchThreadID)
{
    uint value = tid.x;
    for (uint i = 0; i < 3; ++i)
    {
        value += i;
    }
    if (tid.x > 100u)
    {
        value += 1000u;
    }
    outputBuffer[tid.x] = value;
}
)";

static const uint32_t kThreadCount = 4;
static const uint32_t kLoopTripCount = 3;

// Branch-coverage runtime counterpart of `kShaderSource`: exactly one branch
// site per source line, so the expected per-arm table below maps each site to
// its line by content. The sites are a scalar `?:` condition, the left operand
// of each standalone short-circuit `&&` / `||`, and a mixed `&&`/`||` chain
// whose inner `||` sits on its own line. The standalone `||`'s left operand is
// never true, so its true arm records a zero count.
static const char* const kBranchShaderSource = R"(
RWStructuredBuffer<uint> outputBuffer;

[shader("compute")]
[numthreads(4, 1, 1)]
void computeMain(uint3 tid : SV_DispatchThreadID)
{
    uint t = tid.x;
    uint picked = (t == 3u) ? 10u : 20u;
    bool both = (t != 0u) && (t != 2u);
    bool either = (t == 9u) || (t == 2u);
    bool mixed = (t != 3u) &&
        ((t == 1u) || (t == 0u));
    outputBuffer[t] = picked + uint(both) + uint(either) + uint(mixed);
}
)";

// Return the 1-based line number of the first source line containing
// `needle`, or 0 if not found. Locating asserted lines by content keeps the
// expected-count table valid when the shader source is edited.
static uint32_t findLineContaining(const char* source, const char* needle)
{
    uint32_t line = 1;
    for (const char* cursor = source; *cursor;)
    {
        const char* lineEnd = strchr(cursor, '\n');
        size_t lineLength = lineEnd ? size_t(lineEnd - cursor) : strlen(cursor);
        if (String(UnownedStringSlice(cursor, lineLength)).indexOf(needle) >= 0)
            return line;
        if (!lineEnd)
            break;
        cursor = lineEnd + 1;
        ++line;
    }
    return 0;
}

// Read counter slot `index` from a counter buffer of the given element
// width. The instrumented kernel writes native uint64 or uint32 elements
// depending on `-trace-coverage-counter-width`.
static uint64_t readCounter(const void* counters, int counterByteWidth, uint32_t index)
{
    if (counterByteWidth == 8)
        return ((const uint64_t*)counters)[index];
    return ((const uint32_t*)counters)[index];
}

static void diagnoseIfNeeded(slang::IBlob* diagnostics, const char* label)
{
    if (diagnostics && diagnostics->getBufferSize() > 0)
    {
        fprintf(
            stderr,
            "coverageCpuRuntimeDispatch %s diagnostics:\n%s\n",
            label,
            (const char*)diagnostics->getBufferPointer());
    }
}

// Compile the test shader with coverage tracing, execute one 4-thread group
// in-process with a host-bound counter buffer, and hand the filled counters
// and the coverage metadata back for validation. This is the part of the
// documented CPU binding recipe that every coverage mode shares.
struct CoverageDispatchResult
{
    ComPtr<slang::ICoverageTracingMetadata> coverage;
    uint32_t counterCount = 0;
    int counterByteWidth = 0;
    List<uint8_t> counterBytes;
};

static void runHostCallableCoverageShader(
    slang::IGlobalSession* globalSession,
    const char* source,
    const slang::CompilerOptionEntry* coverageOptions,
    uint32_t coverageOptionCount,
    uint32_t* outputValues,
    CoverageDispatchResult* outResult)
{
    slang::TargetDesc targetDesc = {};
    targetDesc.format = SLANG_SHADER_HOST_CALLABLE;
    targetDesc.profile = globalSession->findProfile("sm_5_0");

    slang::SessionDesc sessionDesc = {};
    sessionDesc.targetCount = 1;
    sessionDesc.targets = &targetDesc;
    sessionDesc.compilerOptionEntries = coverageOptions;
    sessionDesc.compilerOptionEntryCount = coverageOptionCount;

    ComPtr<slang::ISession> session;
    SLANG_CHECK_ABORT(globalSession->createSession(sessionDesc, session.writeRef()) == SLANG_OK);

    ComPtr<slang::IBlob> diagnostics;
    auto module = session->loadModuleFromSourceString(
        "coverageCpuRuntime",
        "coverageCpuRuntime.slang",
        source,
        diagnostics.writeRef());
    diagnoseIfNeeded(diagnostics, "loadModule");
    SLANG_CHECK_ABORT(module != nullptr);

    ComPtr<slang::IEntryPoint> entryPoint;
    module->findEntryPointByName("computeMain", entryPoint.writeRef());
    SLANG_CHECK_ABORT(entryPoint != nullptr);

    slang::IComponentType* components[] = {module, entryPoint};
    ComPtr<slang::IComponentType> program;
    SLANG_CHECK_ABORT(
        session->createCompositeComponentType(components, 2, program.writeRef(), nullptr) ==
        SLANG_OK);

    ComPtr<slang::IComponentType> linked;
    diagnostics.setNull();
    SLANG_CHECK_ABORT(program->link(linked.writeRef(), diagnostics.writeRef()) == SLANG_OK);
    diagnoseIfNeeded(diagnostics, "link");

    diagnostics.setNull();
    ComPtr<ISlangSharedLibrary> sharedLibrary;
    SlangResult hostCallableResult =
        linked->getEntryPointHostCallable(0, 0, sharedLibrary.writeRef(), diagnostics.writeRef());
    diagnoseIfNeeded(diagnostics, "getEntryPointHostCallable");
    SLANG_CHECK_ABORT(hostCallableResult == SLANG_OK);

    auto computeFunc = (CpuComputeFunc)sharedLibrary->findFuncByName("computeMain");
    SLANG_CHECK_ABORT(computeFunc != nullptr);

    // Discover the hidden coverage buffer through the synthetic-resource
    // metadata contract, exactly the way a direct CPU host would.
    diagnostics.setNull();
    ComPtr<slang::IMetadata> metadata;
    SLANG_CHECK_ABORT(
        linked->getEntryPointMetadata(0, 0, metadata.writeRef(), diagnostics.writeRef()) ==
        SLANG_OK);

    outResult->coverage = (slang::ICoverageTracingMetadata*)metadata->castAs(
        slang::ICoverageTracingMetadata::getTypeGuid());
    SLANG_CHECK_ABORT(outResult->coverage != nullptr);
    auto syntheticResources = (slang::ISyntheticResourceMetadata*)metadata->castAs(
        slang::ISyntheticResourceMetadata::getTypeGuid());
    SLANG_CHECK_ABORT(syntheticResources != nullptr);

    outResult->counterCount = outResult->coverage->getCounterCount();
    SLANG_CHECK_ABORT(outResult->counterCount > 0);

    SLANG_CHECK_ABORT(syntheticResources->getResourceCount() == 1);
    slang::SyntheticResourceInfo resourceInfo;
    SLANG_CHECK_ABORT(syntheticResources->getResourceInfo(0, &resourceInfo) == SLANG_OK);
    SLANG_CHECK(resourceInfo.uniformOffset >= 0);
    // The CPU representation of the coverage buffer is a
    // (data pointer, element count) pair; the reported stride is the size of
    // that representation in the global-params payload. Abort on mismatch:
    // the payload below is sized from these fields, so continuing with an
    // out-of-contract stride (e.g. the `0` "unavailable" sentinel) would
    // turn a metadata regression into an out-of-bounds write instead of a
    // clean test failure.
    SLANG_CHECK_ABORT(resourceInfo.uniformStride == int32_t(sizeof(CpuStructuredBufferView)));

    // A real host discovers the counter element width from the metadata
    // rather than trusting what it asked for, so exercise that path: read
    // `CoverageBufferInfo::elementByteWidth` and size the counter storage
    // from the reported value. The requested width is asserted by callers.
    slang::CoverageBufferInfo bufferInfo;
    SLANG_CHECK_ABORT(outResult->coverage->getBufferInfo(&bufferInfo) == SLANG_OK);
    SLANG_CHECK_ABORT(bufferInfo.elementByteWidth > 0);
    outResult->counterByteWidth = int(bufferInfo.elementByteWidth);

    // The kernel executes in-process, so host and kernel agree on pointer
    // width and the buffer view can be patched in directly.
    CpuStructuredBufferView outputView;
    outputView.data = outputValues;
    outputView.count = kThreadCount;

    outResult->counterBytes.setCount(Index(outResult->counterCount) * outResult->counterByteWidth);
    memset(outResult->counterBytes.getBuffer(), 0, outResult->counterBytes.getCount());
    CpuStructuredBufferView coverageView;
    coverageView.data = outResult->counterBytes.getBuffer();
    coverageView.count = outResult->counterCount;

    // Build the global-params payload. `outputBuffer` is the only user-declared
    // global, so it sits at offset 0; the synthesized coverage buffer is
    // reported at `uniformOffset`. The two views must not overlap.
    SLANG_CHECK_ABORT(resourceInfo.uniformOffset >= int32_t(sizeof(CpuStructuredBufferView)));
    List<uint8_t> globalParams;
    globalParams.setCount(Index(resourceInfo.uniformOffset) + Index(resourceInfo.uniformStride));
    memset(globalParams.getBuffer(), 0, globalParams.getCount());
    memcpy(globalParams.getBuffer(), &outputView, sizeof(outputView));
    memcpy(
        globalParams.getBuffer() + resourceInfo.uniformOffset,
        &coverageView,
        sizeof(coverageView));

    // Dispatch a single thread group.
    CpuComputeVaryingInput varyingInput;
    varyingInput.endGroupID.x = 1;
    varyingInput.endGroupID.y = 1;
    varyingInput.endGroupID.z = 1;
    computeFunc(&varyingInput, nullptr, globalParams.getBuffer());
}

// Compile `kShaderSource` with line coverage tracing at the requested counter
// width and validate both the kernel's output values and the exact per-line
// coverage counts.
static void runLineCoverageCpuRuntimeTest(
    slang::IGlobalSession* globalSession,
    int counterByteWidth)
{
    slang::CompilerOptionEntry coverageOptions[2] = {};
    coverageOptions[0].name = slang::CompilerOptionName::TraceCoverage;
    coverageOptions[0].value.kind = slang::CompilerOptionValueKind::Int;
    coverageOptions[0].value.intValue0 = 1;
    coverageOptions[1].name = slang::CompilerOptionName::TraceCoverageCounterByteWidth;
    coverageOptions[1].value.kind = slang::CompilerOptionValueKind::Int;
    coverageOptions[1].value.intValue0 = counterByteWidth;

    uint32_t outputValues[kThreadCount] = {};
    CoverageDispatchResult result;
    runHostCallableCoverageShader(
        globalSession,
        kShaderSource,
        coverageOptions,
        SLANG_COUNT_OF(coverageOptions),
        outputValues,
        &result);
    SLANG_CHECK_ABORT(uint32_t(result.counterByteWidth) == uint32_t(counterByteWidth));

    // The instrumented kernel must still compute correct results:
    // outputBuffer[t] = t + (0 + 1 + 2).
    for (uint32_t t = 0; t < kThreadCount; ++t)
        SLANG_CHECK(outputValues[t] == t + 3);

    // Expected exact execution counts per single-statement source line.
    struct ExpectedLine
    {
        const char* statement;
        uint64_t expectedCount;
    };
    const ExpectedLine expectedLines[] = {
        {"uint value = tid.x;", kThreadCount},
        {"value += i;", kThreadCount * kLoopTripCount},
        {"value += 1000u;", 0},
        {"outputBuffer[tid.x] = value;", kThreadCount},
    };

    for (const auto& expected : expectedLines)
    {
        const uint32_t line = findLineContaining(kShaderSource, expected.statement);
        SLANG_CHECK_ABORT(line != 0);

        // Sum every line-entry counter attributed to this source line. The
        // unreached branch must still be instrumented (an entry exists) and
        // read back as zero — that distinguishes "executed zero times" from
        // "not instrumented at all".
        uint32_t entriesOnLine = 0;
        uint64_t totalCount = 0;
        for (uint32_t i = 0; i < result.coverage->getEntryCount(); ++i)
        {
            slang::CoverageEntryInfo entry;
            SLANG_CHECK_ABORT(result.coverage->getEntryInfo(i, &entry) == SLANG_OK);
            if (entry.kind != slang::CoverageEntryKind::Line)
                continue;
            if (entry.line != line)
                continue;
            SLANG_CHECK_ABORT(entry.counterIndex < result.counterCount);
            ++entriesOnLine;
            totalCount += readCounter(
                result.counterBytes.getBuffer(),
                result.counterByteWidth,
                entry.counterIndex);
        }
        SLANG_CHECK(entriesOnLine == 1);
        SLANG_CHECK(totalCount == expected.expectedCount);
    }
}

// Compile `kBranchShaderSource` with branch coverage tracing and validate the
// exact true/false arm counts of every expression branch site: the scalar `?:`
// condition, the left operand of each standalone short-circuit `&&` / `||`,
// and the mixed `&&`/`||` chain (whose inner `||` only runs when the outer
// `&&`'s left operand is true). One 4-thread group runs tid.x = 0..3.
static void runBranchExpressionCoverageCpuRuntimeTest(
    slang::IGlobalSession* globalSession,
    int counterByteWidth)
{
    slang::CompilerOptionEntry coverageOptions[2] = {};
    coverageOptions[0].name = slang::CompilerOptionName::TraceBranchCoverage;
    coverageOptions[0].value.kind = slang::CompilerOptionValueKind::Int;
    coverageOptions[0].value.intValue0 = 1;
    coverageOptions[1].name = slang::CompilerOptionName::TraceCoverageCounterByteWidth;
    coverageOptions[1].value.kind = slang::CompilerOptionValueKind::Int;
    coverageOptions[1].value.intValue0 = counterByteWidth;

    uint32_t outputValues[kThreadCount] = {};
    CoverageDispatchResult result;
    runHostCallableCoverageShader(
        globalSession,
        kBranchShaderSource,
        coverageOptions,
        SLANG_COUNT_OF(coverageOptions),
        outputValues,
        &result);
    SLANG_CHECK_ABORT(uint32_t(result.counterByteWidth) == uint32_t(counterByteWidth));

    // The instrumented kernel must still compute correct results:
    // outputBuffer[t] = picked + both + either + mixed.
    const uint32_t expectedOutput[kThreadCount] = {21, 22, 21, 11};
    for (uint32_t t = 0; t < kThreadCount; ++t)
        SLANG_CHECK(outputValues[t] == expectedOutput[t]);

    // Exactly five sites with two arms each: nothing else is instrumented
    // under branch-only coverage, so a stray counter shows up here.
    SLANG_CHECK_ABORT(result.counterCount == 10);

    struct ExpectedBranchSite
    {
        const char* decidingOperand;
        uint64_t trueArmCount;
        uint64_t falseArmCount;
    };
    const ExpectedBranchSite expectedSites[] = {
        {"(t == 3u) ?", 1, 3},
        {"(t != 0u) &&", 3, 1},
        {"(t == 9u) || (t == 2u)", 0, 4},
        {"(t != 3u) &&", 3, 1},
        {"(t == 1u) || (t == 0u)", 1, 2},
    };

    uint32_t totalBranchEntries = 0;
    for (uint32_t i = 0; i < result.coverage->getEntryCount(); ++i)
    {
        slang::CoverageEntryInfo entry;
        SLANG_CHECK_ABORT(result.coverage->getEntryInfo(i, &entry) == SLANG_OK);
        if (entry.kind == slang::CoverageEntryKind::Branch)
            ++totalBranchEntries;
    }
    SLANG_CHECK(totalBranchEntries == 10);

    for (const auto& expected : expectedSites)
    {
        const uint32_t line = findLineContaining(kBranchShaderSource, expected.decidingOperand);
        SLANG_CHECK_ABORT(line != 0);

        // Both arms of the site land on the deciding operand's line, carry
        // the site's ID, and must each exist even when one never ran — the
        // standalone `||`'s true arm reads back as zero because its left
        // operand is never true, which distinguishes "executed zero times"
        // from "not instrumented at all".
        uint32_t entriesOnLine = 0;
        bool haveBranchSiteID = false;
        uint32_t branchSiteID = 0;
        uint64_t armCounts[2] = {0, 0};
        for (uint32_t i = 0; i < result.coverage->getEntryCount(); ++i)
        {
            slang::CoverageEntryInfo entry;
            SLANG_CHECK_ABORT(result.coverage->getEntryInfo(i, &entry) == SLANG_OK);
            if (entry.kind != slang::CoverageEntryKind::Branch)
                continue;
            if (entry.line != line)
                continue;
            ++entriesOnLine;
            if (haveBranchSiteID)
            {
                SLANG_CHECK_ABORT(branchSiteID == entry.branchSiteID);
            }
            else
            {
                branchSiteID = entry.branchSiteID;
                haveBranchSiteID = true;
            }
            SLANG_CHECK_ABORT(entry.branchArmID == 1 || entry.branchArmID == 2);
            SLANG_CHECK_ABORT(
                entry.branchArmKind == (entry.branchArmID == 1
                                            ? slang::CoverageBranchArmKind::TrueArm
                                            : slang::CoverageBranchArmKind::FalseArm));
            SLANG_CHECK_ABORT(entry.counterIndex < result.counterCount);
            armCounts[entry.branchArmID - 1] += readCounter(
                result.counterBytes.getBuffer(),
                result.counterByteWidth,
                entry.counterIndex);
        }

        SLANG_CHECK(entriesOnLine == 2);
        SLANG_CHECK(armCounts[0] == expected.trueArmCount);
        SLANG_CHECK(armCounts[1] == expected.falseArmCount);
    }
}

} // anonymous namespace

// Coverage instrumentation is gated off for the LLVM-emitted CPU path
// (`isCoverageInstrumentationTargetSupported`), and `slang-llvm` availability
// varies per machine, so these tests require a real downstream C++ compiler
// and pin it for the host-callable transition on a private global session.
static bool configureHostCallableCppCompiler(slang::IGlobalSession* globalSession)
{
    const SlangPassThrough cppCompilers[] = {
        SLANG_PASS_THROUGH_VISUAL_STUDIO,
        SLANG_PASS_THROUGH_GCC,
        SLANG_PASS_THROUGH_CLANG,
    };
    SlangPassThrough cppCompiler = SLANG_PASS_THROUGH_NONE;
    for (auto candidate : cppCompilers)
    {
        if (SLANG_SUCCEEDED(globalSession->checkPassThroughSupport(candidate)))
        {
            cppCompiler = candidate;
            break;
        }
    }
    if (cppCompiler == SLANG_PASS_THROUGH_NONE)
        return false;
    globalSession->setDefaultDownstreamCompiler(SLANG_SOURCE_LANGUAGE_CPP, cppCompiler);
    globalSession->setDownstreamCompilerForTransition(
        SLANG_CPP_SOURCE,
        SLANG_SHADER_HOST_CALLABLE,
        cppCompiler);
    return true;
}

SLANG_UNIT_TEST(coverageCpuRuntimeDispatch)
{
    ComPtr<slang::IGlobalSession> globalSession;
    SLANG_CHECK_ABORT(
        slang_createGlobalSession(SLANG_API_VERSION, globalSession.writeRef()) == SLANG_OK);
    if (!configureHostCallableCppCompiler(globalSession))
    {
        SLANG_IGNORE_TEST;
    }

    // Default 64-bit counters exercise `_slang_atomic_add_u64` at runtime;
    // the opt-down width exercises `_slang_atomic_add_u32`.
    runLineCoverageCpuRuntimeTest(globalSession, 8);
    runLineCoverageCpuRuntimeTest(globalSession, 4);
}

SLANG_UNIT_TEST(coverageBranchExpressionCpuRuntimeDispatch)
{
    ComPtr<slang::IGlobalSession> globalSession;
    SLANG_CHECK_ABORT(
        slang_createGlobalSession(SLANG_API_VERSION, globalSession.writeRef()) == SLANG_OK);
    if (!configureHostCallableCppCompiler(globalSession))
    {
        SLANG_IGNORE_TEST;
    }

    runBranchExpressionCoverageCpuRuntimeTest(globalSession, 8);
    runBranchExpressionCoverageCpuRuntimeTest(globalSession, 4);
}
