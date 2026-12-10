//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK): -std 2025

// This test verifies the accepted range of the [DeprecatedSince] language
// version, and that version -1 deprecates a declaration in every language
// version.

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

[numthreads(1, 1, 1)]
void main()
{
    var s1 : DeprecatedStructSinceMin;
//CHECK:     ^^^^^^^^^^^^^^^^^^^^^^^^ use of deprecated declaration
//CHECK:     ^^^^^^^^^^^^^^^^^^^^^^^^ DeprecatedStructSinceMin has been deprecated since language version '-1': Min

    var s2 : DeprecatedStructSinceMax;
}
