// Slang 202c makes a missing return in a non-void function an error on every target, and that error
// is not one of the validations that `-disable-non-essential-validations` skips. Slang 2026 and
// earlier keep the target-dependent behavior: a warning everywhere, plus an error for the targets
// whose downstream compilers reject the missing return.

//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK_202C): -std 202c
//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK_202C): -std 202c -entry computeMain -stage compute -target hlsl
//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK_202C): -std 202c -entry computeMain -stage compute -target metal
//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK_202C): -std 202c -entry computeMain -stage compute -target cpp
//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK_202C): -std 202c -entry computeMain -stage compute -target cuda
//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK_202C): -std 202c -entry computeMain -stage compute -target spirv
//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK_202C): -std 202c -entry computeMain -stage compute -target hlsl -disable-non-essential-validations
//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK_202C): -std 202c -entry computeMain -stage compute -target hlsl -minimum-slang-optimization

//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK_2026): -std 2026 -entry computeMain -stage compute -target hlsl
//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK_2026_STRICT): -std 2026 -entry computeMain -stage compute -target spirv

RWStructuredBuffer<int> outputBuffer;

//CHECK_2026: warning E41010
//CHECK_2026_STRICT: warning E41010
//CHECK_2026_STRICT: error E41009
//CHECK_2026_STRICT: non-void function must return in all cases for target 'spirv'
int returnsOnSomePaths(int x)
/*CHECK_202C:
    ^^^^^^^^^^^^^^^^^^ error E41009
    ^^^^^^^^^^^^^^^^^^ non-void function must return in all cases in Slang 202c or later
*/
{
    if (x > 0)
        return 1;
}

int returnsFromInfiniteLoop(int x)
{
    // The end of this function is unreachable, so no language version reports it.
    for (;;)
    {
        if (x > 0)
            return x;
        x += 1;
    }
}

[numthreads(1, 1, 1)]
void computeMain()
{
    outputBuffer[0] = returnsOnSomePaths(-1) + returnsFromInfiniteLoop(-1);
}
