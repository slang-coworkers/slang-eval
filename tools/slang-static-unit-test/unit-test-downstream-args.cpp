// unit-test-downstream-args.cpp
//
// Tests for CompilerOptionSet::getDownstreamArgs, the accessor that gathers the arguments forwarded
// to a downstream compiler (nvrtc, dxc, ...).

#include "slang/slang-compiler-options.h"
#include "unit-test/slang-unit-test.h"

using namespace Slang;

static CompilerOptionValue makeDownstreamArgsValue(const char* tool, const char* args)
{
    CompilerOptionValue value;
    value.kind = CompilerOptionValueKind::String;
    value.stringValue = tool;
    value.stringValue2 = args;
    return value;
}

// Multiple `DownstreamArgs` entries for the same tool are concatenated in insertion order.
SLANG_UNIT_TEST(downstreamArgsForSameToolAreConcatenated)
{
    CompilerOptionSet options;

    options.add(CompilerOptionName::DownstreamArgs, makeDownstreamArgsValue("nvrtc", "--first"));
    options.add(CompilerOptionName::DownstreamArgs, makeDownstreamArgsValue("nvrtc", "--second"));

    List<String> args = options.getDownstreamArgs(String("nvrtc"));

    SLANG_CHECK_ABORT(args.getCount() == 2);
    SLANG_CHECK(args[0] == "--first");
    SLANG_CHECK(args[1] == "--second");
}

// `DownstreamArgs` is level-local (see `CompilerOptionSet::isLevelLocal`): merging another
// option set in appends same-tool entries instead of matching them by tool name, so every
// level's arguments survive the merge. `overrideWith` is how `TargetProgram` loads the
// program's (for example link-time) options onto the levels it already composed, so it must
// append rather than replace.
SLANG_UNIT_TEST(downstreamArgsOverrideAppendsSameToolEntries)
{
    CompilerOptionSet sessionOptions;
    sessionOptions.add(
        CompilerOptionName::DownstreamArgs,
        makeDownstreamArgsValue("nvrtc", "--gpu-architecture=compute_86"));

    CompilerOptionSet linkOptions;
    linkOptions.add(
        CompilerOptionName::DownstreamArgs,
        makeDownstreamArgsValue("nvrtc", "--fmad=false"));

    sessionOptions.overrideWith(linkOptions);

    List<String> args = sessionOptions.getDownstreamArgs(String("nvrtc"));

    SLANG_CHECK_ABORT(args.getCount() == 2);
    SLANG_CHECK(args[0] == "--gpu-architecture=compute_86");
    SLANG_CHECK(args[1] == "--fmad=false");
}

// Level-local entries are never inherited and are removed from a wholesale copy: `TargetProgram`
// composes them from each level's own set, so a set that inherited or copied them would hand the
// composition step the same entries twice.
SLANG_UNIT_TEST(downstreamArgsAreNotInheritedOrWholesaleCopied)
{
    CompilerOptionSet sessionOptions;
    sessionOptions.add(
        CompilerOptionName::DownstreamArgs,
        makeDownstreamArgsValue("nvrtc", "--gpu-architecture=compute_86"));
    sessionOptions.add(CompilerOptionName::Include, String("include/path"));

    CompilerOptionSet inherited;
    inherited.inheritFrom(sessionOptions);
    SLANG_CHECK_ABORT(!inherited.hasOption(CompilerOptionName::DownstreamArgs));
    SLANG_CHECK(inherited.hasOption(CompilerOptionName::Include));

    CompilerOptionSet wholesaleCopy = sessionOptions;
    wholesaleCopy.dropLevelLocal();
    SLANG_CHECK_ABORT(!wholesaleCopy.hasOption(CompilerOptionName::DownstreamArgs));
    SLANG_CHECK(wholesaleCopy.hasOption(CompilerOptionName::Include));
}

// `TargetProgram` seeds its option set with the session's then the target's `DownstreamArgs`,
// and its `overrideWith` of the program's options appends the program's (link-time) entries,
// so one tool receives the three levels' arguments in that order. That order defines the
// precedence for same-tool flags: the more specific the level, the later its arguments.
SLANG_UNIT_TEST(downstreamArgsComposeSessionTargetAndProgramLevels)
{
    CompilerOptionSet sessionOptions;
    sessionOptions.add(
        CompilerOptionName::DownstreamArgs,
        makeDownstreamArgsValue("nvrtc", "--gpu-architecture=compute_86"));
    CompilerOptionSet targetOptions;
    targetOptions.add(
        CompilerOptionName::DownstreamArgs,
        makeDownstreamArgsValue("nvrtc", "--disable-warnings"));
    CompilerOptionSet programOptions;
    programOptions.add(
        CompilerOptionName::DownstreamArgs,
        makeDownstreamArgsValue("nvrtc", "--fmad=false"));

    CompilerOptionSet composed;
    composed.add(
        CompilerOptionName::DownstreamArgs,
        *sessionOptions.options.tryGetValue(CompilerOptionName::DownstreamArgs));
    composed.add(
        CompilerOptionName::DownstreamArgs,
        *targetOptions.options.tryGetValue(CompilerOptionName::DownstreamArgs));
    composed.overrideWith(programOptions);
    composed.inheritFrom(targetOptions);

    List<String> args = composed.getDownstreamArgs(String("nvrtc"));

    SLANG_CHECK_ABORT(args.getCount() == 3);
    SLANG_CHECK(args[0] == "--gpu-architecture=compute_86");
    SLANG_CHECK(args[1] == "--disable-warnings");
    SLANG_CHECK(args[2] == "--fmad=false");
}
