// Helper for api-deprecated-since.slang. Its language version is newer
// than some of the importing runs, so it checks that the language version
// of the importing module decides whether a usage attribute applies.

//TEST:SIMPLE:

#language slang 2026

[DeprecatedSince(2026, "Use NewHelperStruct.")]
public struct OldHelperStruct
{
}

public struct NewHelperStruct
{
}
