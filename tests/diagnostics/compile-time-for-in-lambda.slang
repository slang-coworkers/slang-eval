// A lambda inside parentheses is parsed speculatively, which discards parser diagnostics, so the
// compile-time `$for` in its body must still be diagnosed with the deprecation or removal message.
// The checker visits a lambda body once for the lambda expression and once for the synthesized
// function, so these runs are non-exhaustive and only require the expected message to appear.

//DIAGNOSTIC_TEST:SIMPLE(diag=NONE):-target hlsl -stage compute -entry computeMain
//DIAGNOSTIC_TEST:SIMPLE(diag=WARN,non-exhaustive):-std 2026 -target hlsl -stage compute -entry computeMain
//DIAGNOSTIC_TEST:SIMPLE(diag=ERR,non-exhaustive):-std 202c -target hlsl -stage compute -entry computeMain -DREMOVED

RWStructuredBuffer<int> outputBuffer;

[numthreads(1, 1, 1)]
void computeMain()
{
#ifndef REMOVED
    let addOneAndTwo = ((int x) =>
    {
        int s = x;
        $for (j in Range(1, 3))
/*WARN:
        ^ compile-time '$for' is deprecated and will be removed in Slang 202c; use a 'for' loop with the '[ForceUnroll]' attribute instead.
*/
        {
            s += j;
        }
        return s;
    });
#else
    let addOneAndTwo = ((int x) =>
    {
        int s = x;
        $for (j in Range(1, 3))
/*ERR:
        ^ compile-time '$for' has been removed in Slang 202c; use a 'for' loop with the '[ForceUnroll]' attribute instead.
*/
        {
            s += j;
        }
        return s;
    });
#endif

    outputBuffer[0] = addOneAndTwo(0);
}
