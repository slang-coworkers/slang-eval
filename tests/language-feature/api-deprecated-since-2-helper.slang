// Helper for api-deprecated-since-2.slang for checking that imported
// symbols are checked correctly against the language version of the importer

//TEST:SIMPLE:

// Note: keep this version below what is in api-deprecated-since-2.slang
#language slang 2025

[DeprecatedSince(2026, "This struct is deprecated from Slang 2026 on")]
public struct DeprecatedStructSince2026
{
}

[deprecated("This struct is deprecated")]
[DeprecatedSince(2027, "This struct is deprecated from Slang 2027 on")]
public struct DeprecatedStructSince2027
{
}

[deprecated("This struct is deprecated")]
[DeprecatedSince(2026, "This struct is deprecated from Slang 2026 on")]
[RemovedSince(2027, "This struct is removed from Slang 2027 on")]
public struct DeprecatedThenRemovedStruct
{
}

[deprecated("This struct is deprecated")]
[DeprecatedSince(2025, "This struct is deprecated from Slang 2025 on")]
[RemovedSince(2026, "This struct is removed from Slang 2026 on")]
public struct RemovedOverridesDeprecatedStruct
{
}

void checkAccess()
{
    var s1 : DeprecatedStructSince2026;
}
