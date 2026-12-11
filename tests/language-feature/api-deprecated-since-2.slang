//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK): -std 2026

// This test verifies the [DeprecatedSince] logic, its interaction with
// [deprecated] and [RemovedSince], and the boundaries of its arguments.
//
// Note: When Slang language version 2026 is deprecated, please bump up
// the DeprecatedSince language versions in this test.

import "api-deprecated-since-2-helper";


// attribute boundaries

[DeprecatedSince(-2, "Min-1")]
/*CHECK:
 ^^^^^^^^^^^^^^^ 'DeprecatedSince' argument 'version' is outside allowed range
 ^^^^^^^^^^^^^^^ valid range: [-1, 9999]
*/
struct DeprecatedStructSinceMinMinus1
{
}

[DeprecatedSince(-1, "Min")]
struct DeprecatedStructSinceMin
{
}

[DeprecatedSince(9999, "Max")]
struct DeprecatedStructSinceMax
{
}

[DeprecatedSince(10000, "Max+1")]
/*CHECK:
 ^^^^^^^^^^^^^^^ 'DeprecatedSince' argument 'version' is outside allowed range
 ^^^^^^^^^^^^^^^ valid range: [-1, 9999]
*/
struct DeprecatedStructSinceMaxPlus1
{
}


[numthreads(1,1,1)]
void main(uint3 threadId : SV_DispatchThreadID)
{
    // [DeprecatedSince(-1)]: deprecated at every language version, so also at 2026.
    var m : DeprecatedStructSinceMin;
//CHECK:    ^^^^^^^^^^^^^^^^^^^^^^^^ use of deprecated declaration
//CHECK:    ^^^^^^^^^^^^^^^^^^^^^^^^ DeprecatedStructSinceMin has been deprecated since language version '-1': Min

    // [DeprecatedSince(9999)]: scheduled for a version beyond this one.
    var x : DeprecatedStructSinceMax;

    // [DeprecatedSince(2026)] on an imported declaration: the importer's
    // language version (2026) decides, not the helper's (2025).
    var d : DeprecatedStructSince2026;
//CHECK:    ^^^^^^^^^^^^^^^^^^^^^^^^^ use of deprecated declaration
//CHECK:    ^^^^^^^^^^^^^^^^^^^^^^^^^ DeprecatedStructSince2026 has been deprecated since language version '2026': This struct is deprecated from Slang 2026 on

    // [deprecated] + [DeprecatedSince(2027)]: not yet deprecated at 2026,
    // so only the plain, unconditional deprecation applies.
    var f : DeprecatedStructSince2027;
//CHECK:    ^^^^^^^^^^^^^^^^^^^^^^^^^ use of deprecated declaration
//CHECK:    ^^^^^^^^^^^^^^^^^^^^^^^^^ DeprecatedStructSince2027 has been deprecated: This struct is deprecated

    // [deprecated] + [DeprecatedSince(2026)] + [RemovedSince(2027)]:
    // deprecated from 2026 on, removal not yet reached.
    var s : DeprecatedThenRemovedStruct;
//CHECK:    ^^^^^^^^^^^^^^^^^^^^^^^^^^^ use of deprecated declaration
//CHECK:    ^^^^^^^^^^^^^^^^^^^^^^^^^^^ DeprecatedThenRemovedStruct has been deprecated since language version '2026': This struct is deprecated from Slang 2026 on

    // [deprecated] + [DeprecatedSince(2025)] + [RemovedSince(2026)]:
    // the removal error takes precedence over the deprecation warning.
    var r : RemovedOverridesDeprecatedStruct;
//CHECK:    ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ use of removed declaration
//CHECK:    ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ RemovedOverridesDeprecatedStruct has been removed since language version '2026': This struct is removed from Slang 2026 on
}
