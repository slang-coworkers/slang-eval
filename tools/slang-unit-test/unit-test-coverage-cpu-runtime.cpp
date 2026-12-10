// unit-test-coverage-cpu-runtime.cpp

#include "core/slang-list.h"
#include "core/slang-string-util.h"
#include "core/slang-string.h"
#include "slang-com-ptr.h"
#include "slang.h"
#include "unit-test/slang-unit-test.h"

#include <stdint.h>
#include <stdio.h>
#include <string.h>

using namespace Slang;

// End-to-end runtime tests for the CPU shader-coverage path.
//
// The compile-time contract (metadata shape, atomic helper selection,
// GlobalParams packing) is covered by `unit-test-coverage-tracing-metadata.cpp`
// and the filecheck tests under `tests/language-feature/coverage/`. What none
// of those verify is that a host following the documented CPU binding recipe
// actually observes correct execution counts. These tests close that gap:
//
//   1. compile a compute shader with `-trace-coverage` (or
//      `-trace-branch-coverage`) for `SLANG_SHADER_HOST_CALLABLE`,
//   2. discover the hidden `__slang_coverage` buffer through
//      `ISyntheticResourceMetadata`'s CPU uniform-marshaling contract
//      (`uniformOffset` / `uniformStride`),
//   3. write a host-allocated counter buffer view into the global-params
//      payload at that offset,
//   4. invoke the kernel in-process through `getEntryPointHostCallable`,
//   5. validate the counter values against the exact execution counts the
//      dispatch must produce: per line (including a zero count for an
//      unreached branch) for both the default uint64 and opt-down uint32
//      counter widths, and per branch arm for `?:`, `&&`, `||` and `if`.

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
            "coverage CPU runtime %s diagnostics:\n%s\n",
            label,
            (const char*)diagnostics->getBufferPointer());
    }
}

// The host's view of one instrumented dispatch: the coverage metadata the
// compiler reported, the counter buffer contents the kernel wrote, and the
// kernel's per-thread output values. `metadata` owns `coverage`.
struct CoverageDispatch
{
    ComPtr<slang::IMetadata> metadata;
    slang::ICoverageTracingMetadata* coverage = nullptr;
    int counterByteWidth = 0;
    List<uint8_t> counterBytes;
    uint32_t outputValues[kThreadCount] = {};

    uint64_t getCounter(uint32_t index) const
    {
        return readCounter(counterBytes.getBuffer(), counterByteWidth, index);
    }
};

// Compile `source` for `SLANG_SHADER_HOST_CALLABLE` with the given coverage
// options, bind a zero-initialized counter buffer through the synthetic
// resource metadata the way a direct CPU host would, and execute one
// 4-thread group in-process. The metadata must report counters
// `expectedCounterByteWidth` bytes wide.
static void compileAndDispatch(
    slang::IGlobalSession* globalSession,
    const char* source,
    const slang::CompilerOptionEntry* options,
    uint32_t optionCount,
    int expectedCounterByteWidth,
    CoverageDispatch& outDispatch)
{
    slang::TargetDesc targetDesc = {};
    targetDesc.format = SLANG_SHADER_HOST_CALLABLE;
    targetDesc.profile = globalSession->findProfile("sm_5_0");

    slang::SessionDesc sessionDesc = {};
    sessionDesc.targetCount = 1;
    sessionDesc.targets = &targetDesc;
    sessionDesc.compilerOptionEntries = options;
    sessionDesc.compilerOptionEntryCount = optionCount;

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
    SLANG_CHECK_ABORT(
        linked->getEntryPointMetadata(
            0,
            0,
            outDispatch.metadata.writeRef(),
            diagnostics.writeRef()) == SLANG_OK);
    auto metadata = outDispatch.metadata.get();

    auto coverage = (slang::ICoverageTracingMetadata*)metadata->castAs(
        slang::ICoverageTracingMetadata::getTypeGuid());
    SLANG_CHECK_ABORT(coverage != nullptr);
    outDispatch.coverage = coverage;
    auto syntheticResources = (slang::ISyntheticResourceMetadata*)metadata->castAs(
        slang::ISyntheticResourceMetadata::getTypeGuid());
    SLANG_CHECK_ABORT(syntheticResources != nullptr);

    const uint32_t counterCount = coverage->getCounterCount();
    SLANG_CHECK_ABORT(counterCount > 0);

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
    // `CoverageBufferInfo::elementByteWidth`, check it matches the expected
    // width, and size the counter storage from the reported value. The check
    // aborts before dispatch, because a kernel writing wider counters than
    // the storage holds would write out of bounds.
    slang::CoverageBufferInfo bufferInfo;
    SLANG_CHECK_ABORT(coverage->getBufferInfo(&bufferInfo) == SLANG_OK);
    SLANG_CHECK_ABORT(bufferInfo.elementByteWidth == uint32_t(expectedCounterByteWidth));
    outDispatch.counterByteWidth = int(bufferInfo.elementByteWidth);

    // The kernel executes in-process, so host and kernel agree on pointer
    // width and the buffer view can be patched in directly.
    CpuStructuredBufferView outputView;
    outputView.data = outDispatch.outputValues;
    outputView.count = kThreadCount;

    List<uint8_t>& counterBytes = outDispatch.counterBytes;
    counterBytes.setCount(Index(counterCount) * outDispatch.counterByteWidth);
    memset(counterBytes.getBuffer(), 0, counterBytes.getCount());
    CpuStructuredBufferView coverageView;
    coverageView.data = counterBytes.getBuffer();
    coverageView.count = counterCount;

    // Build the global-params payload. `outputBuffer` is the only
    // user-declared global, so it sits at offset 0; the synthesized coverage
    // buffer is reported at `uniformOffset`. The two views must not overlap.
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

// Compile the test shader with coverage tracing at the requested counter
// width, execute one 4-thread group in-process with a host-bound counter
// buffer, and validate both the kernel's output values and the exact
// per-line coverage counts.
static void runCoverageCpuRuntimeTest(slang::IGlobalSession* globalSession, int counterByteWidth)
{
    slang::CompilerOptionEntry coverageOptions[2] = {};
    coverageOptions[0].name = slang::CompilerOptionName::TraceCoverage;
    coverageOptions[0].value.kind = slang::CompilerOptionValueKind::Int;
    coverageOptions[0].value.intValue0 = 1;
    coverageOptions[1].name = slang::CompilerOptionName::TraceCoverageCounterByteWidth;
    coverageOptions[1].value.kind = slang::CompilerOptionValueKind::Int;
    coverageOptions[1].value.intValue0 = counterByteWidth;

    CoverageDispatch dispatch;
    compileAndDispatch(
        globalSession,
        kShaderSource,
        coverageOptions,
        SLANG_COUNT_OF(coverageOptions),
        counterByteWidth,
        dispatch);
    auto coverage = dispatch.coverage;
    const uint32_t counterCount = coverage->getCounterCount();
    const uint32_t* outputValues = dispatch.outputValues;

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
        for (uint32_t i = 0; i < coverage->getEntryCount(); ++i)
        {
            slang::CoverageEntryInfo entry;
            SLANG_CHECK_ABORT(coverage->getEntryInfo(i, &entry) == SLANG_OK);
            if (entry.kind != slang::CoverageEntryKind::Line)
                continue;
            if (entry.line != line)
                continue;
            SLANG_CHECK_ABORT(entry.counterIndex < counterCount);
            ++entriesOnLine;
            totalCount += dispatch.getCounter(entry.counterIndex);
        }
        SLANG_CHECK(entriesOnLine == 1);
        SLANG_CHECK(totalCount == expected.expectedCount);
    }
}

// Each branch site is attributed to the expression its arms record: the
// condition of an `if` or a `?:`, the left operand of `&&` or `||`. Sites that
// share a line are told apart by column. The mixed chain parses as
// `(A && B) || (C && D)`, so its `||` records `A && B`, whose position is that
// expression's `&&` token; the `if` records its whole condition, whose position
// is its `&&` token, while the `&&` inside records `(t != 0u)`.
static const char* const kExpressionBranchShaderSource = R"(
RWStructuredBuffer<uint> outputBuffer;

[shader("compute")]
[numthreads(4, 1, 1)]
void computeMain(uint3 tid : SV_DispatchThreadID)
{
    uint t = tid.x;
    uint picked = (t == 3u) ? 10u : 20u;
    uint nested = (t == 0u) ? 100u : (t == 1u) ? 200u : 300u;
    bool both = (t != 0u) && (t != 2u);
    bool either = (t == 1u) || (t == 2u);
    bool mixed = (t != 0u) && (t != 2u) || (t == 2u) && (t != 3u);
    uint value = picked + nested + uint(both) + uint(either) * 2u + uint(mixed) * 4u;
    if ((t != 0u) && (t != 3u))
        value += 1000u;
    outputBuffer[t] = value;
}
)";

// Return the 1-based column of the first match of `needle` on 1-based source
// line `line`, or 0 if there is none.
static uint32_t findColumnOnLine(const char* source, uint32_t line, const char* needle)
{
    List<UnownedStringSlice> lines;
    StringUtil::calcLines(UnownedStringSlice(source), lines);
    if (line == 0 || line > uint32_t(lines.getCount()))
        return 0;
    const Index column = lines[line - 1].indexOf(UnownedStringSlice(needle));
    return column < 0 ? 0 : uint32_t(column + 1);
}

// Compile the expression shader with branch coverage, execute one 4-thread
// group, and validate the exact true/false arm counts of every `?:`, `&&`
// and `||` site, and of an `if` whose condition is an `&&`. With `t` in 0..3:
//   - `(t == 3u) ? ...` takes the true arm once and the false arm three times;
//   - the nested `(t == 1u) ? ...` is reached only by the three threads that
//     fail `t == 0u`;
//   - `(t != 0u) && ...` is true for three threads, so its right operand is
//     evaluated three times;
//   - `(t == 1u) || ...` is true once, so its right operand is evaluated three
//     times;
//   - in the mixed chain, the `||` sees `A && B` true for t = 1 and t = 3, and
//     only t = 0 and t = 2 reach the second `&&`;
//   - the `if` is taken by t = 1 and t = 2.
static void runExpressionBranchCoverageTest(slang::IGlobalSession* globalSession)
{
    slang::CompilerOptionEntry coverageOption = {};
    coverageOption.name = slang::CompilerOptionName::TraceBranchCoverage;
    coverageOption.value.kind = slang::CompilerOptionValueKind::Int;
    coverageOption.value.intValue0 = 1;

    // Branch coverage alone keeps the default 64-bit counters.
    CoverageDispatch dispatch;
    compileAndDispatch(
        globalSession,
        kExpressionBranchShaderSource,
        &coverageOption,
        1,
        8,
        dispatch);
    auto coverage = dispatch.coverage;
    const uint32_t counterCount = coverage->getCounterCount();

    // The instrumented kernel must still compute
    // picked + nested + both + 2 * either + 4 * mixed, plus 1000 when the
    // `if` is taken.
    const uint32_t expectedOutputs[kThreadCount] = {120, 1227, 1326, 315};
    for (uint32_t t = 0; t < kThreadCount; ++t)
        SLANG_CHECK(dispatch.outputValues[t] == expectedOutputs[t]);

    struct ExpectedSite
    {
        const char* lineText;
        // The first match on the line starts the expression the site records.
        const char* recordedText;
        uint64_t trueCount;
        uint64_t falseCount;
    };
    const ExpectedSite expectedSites[] = {
        {"uint picked =", "(t == 3u)", 1, 3},
        {"uint nested =", "(t == 0u)", 1, 3},
        {"uint nested =", "(t == 1u)", 1, 2},
        {"bool both =", "(t != 0u)", 3, 1},
        {"bool either =", "(t == 1u)", 1, 3},
        {"bool mixed =", "(t != 0u)", 3, 1},
        {"bool mixed =", "&&", 2, 2},
        {"bool mixed =", "(t == 2u)", 1, 1},
        {"if ((t != 0u) && (t != 3u))", "&&", 2, 2},
        {"if ((t != 0u) && (t != 3u))", "(t != 0u)", 3, 1},
    };
    const uint32_t expectedSiteCount = SLANG_COUNT_OF(expectedSites);

    uint32_t branchEntryCount = 0;
    for (uint32_t i = 0; i < coverage->getEntryCount(); ++i)
    {
        slang::CoverageEntryInfo entry;
        SLANG_CHECK_ABORT(coverage->getEntryInfo(i, &entry) == SLANG_OK);
        if (entry.kind == slang::CoverageEntryKind::Branch)
            ++branchEntryCount;
    }
    SLANG_CHECK(branchEntryCount == 2 * expectedSiteCount);

    uint32_t siteIDs[SLANG_COUNT_OF(expectedSites)] = {};
    for (uint32_t s = 0; s < expectedSiteCount; ++s)
    {
        const ExpectedSite& expected = expectedSites[s];
        const uint32_t line = findLineContaining(kExpressionBranchShaderSource, expected.lineText);
        SLANG_CHECK_ABORT(line != 0);
        const uint32_t column =
            findColumnOnLine(kExpressionBranchShaderSource, line, expected.recordedText);
        SLANG_CHECK_ABORT(column != 0);

        // Exactly one true arm and one false arm sit at this position, and
        // they share one branch-site ID.
        uint32_t trueArms = 0;
        uint32_t falseArms = 0;
        uint32_t trueSiteID = 0;
        uint32_t falseSiteID = 0;
        uint64_t trueCount = 0;
        uint64_t falseCount = 0;
        for (uint32_t i = 0; i < coverage->getEntryCount(); ++i)
        {
            slang::CoverageEntryInfo entry;
            SLANG_CHECK_ABORT(coverage->getEntryInfo(i, &entry) == SLANG_OK);
            if (entry.kind != slang::CoverageEntryKind::Branch || entry.line != line ||
                entry.startColumn != column)
                continue;
            SLANG_CHECK_ABORT(entry.counterIndex < counterCount);
            if (entry.branchArmKind == slang::CoverageBranchArmKind::TrueArm)
            {
                ++trueArms;
                trueSiteID = entry.branchSiteID;
                trueCount = dispatch.getCounter(entry.counterIndex);
            }
            else if (entry.branchArmKind == slang::CoverageBranchArmKind::FalseArm)
            {
                ++falseArms;
                falseSiteID = entry.branchSiteID;
                falseCount = dispatch.getCounter(entry.counterIndex);
            }
        }
        SLANG_CHECK(trueArms == 1);
        SLANG_CHECK(falseArms == 1);
        SLANG_CHECK(trueSiteID != 0 && trueSiteID == falseSiteID);
        SLANG_CHECK(trueCount == expected.trueCount);
        SLANG_CHECK(falseCount == expected.falseCount);
        siteIDs[s] = trueSiteID;
    }

    // Every source site, including the `if` and the `&&` in its condition,
    // is a distinct branch site.
    for (uint32_t a = 0; a < expectedSiteCount; ++a)
        for (uint32_t b = a + 1; b < expectedSiteCount; ++b)
            SLANG_CHECK(siteIDs[a] != siteIDs[b]);
}

// Create a private global session whose C++ downstream compiler is pinned
// for the host-callable transition, or ignore the calling test when the
// machine has none.
//
// Coverage instrumentation is gated off for the LLVM-emitted CPU path
// (`isCoverageInstrumentationTargetSupported`), and `slang-llvm` availability
// varies per machine, so these tests require a real downstream C++ compiler.
static void createCppHostCallableGlobalSession(ComPtr<slang::IGlobalSession>& outGlobalSession)
{
    SLANG_CHECK_ABORT(
        slang_createGlobalSession(SLANG_API_VERSION, outGlobalSession.writeRef()) == SLANG_OK);
    auto globalSession = outGlobalSession.get();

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
    {
        SLANG_IGNORE_TEST;
    }
    globalSession->setDefaultDownstreamCompiler(SLANG_SOURCE_LANGUAGE_CPP, cppCompiler);
    globalSession->setDownstreamCompilerForTransition(
        SLANG_CPP_SOURCE,
        SLANG_SHADER_HOST_CALLABLE,
        cppCompiler);
}

} // anonymous namespace

SLANG_UNIT_TEST(coverageCpuRuntimeDispatch)
{
    ComPtr<slang::IGlobalSession> globalSession;
    createCppHostCallableGlobalSession(globalSession);

    // Default 64-bit counters exercise `_slang_atomic_add_u64` at runtime;
    // the opt-down width exercises `_slang_atomic_add_u32`.
    runCoverageCpuRuntimeTest(globalSession, 8);
    runCoverageCpuRuntimeTest(globalSession, 4);
}

SLANG_UNIT_TEST(coverageCpuRuntimeExpressionBranches)
{
    ComPtr<slang::IGlobalSession> globalSession;
    createCppHostCallableGlobalSession(globalSession);
    runExpressionBranchCoverageTest(globalSession);
}
