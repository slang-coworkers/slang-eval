//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK):

// Under the default (legacy) language version, none of the future-dated
// [DeprecatedSince] deprecations below apply yet, so every use stays silent.

[DeprecatedSince(2025, "This will be removed in Slang 2026. Please switch to newFunction().")]
[RemovedSince(2026, "Use newFunction(), instead.")]
int oldFunction()
{
    return 0;
}

int newFunction()
{
    return 0;
}

[DeprecatedSince(2027, "This struct is deprecated from Slang 2027 on")]
struct FutureStruct
{
}

// The only diagnostic in this file: the version argument is out of range.
[DeprecatedSince(-2, "Bad")]
/*CHECK:
 ^^^^^^^^^^^^^^^ 'DeprecatedSince' argument 'version' is outside allowed range
 ^^^^^^^^^^^^^^^ valid range: [-1, 9999]
*/
struct BadVersionStruct
{
}

[numthreads(1,1,1)]
void main(uint3 threadId : SV_DispatchThreadID)
{
    int x = oldFunction();
    var s : FutureStruct;
}
