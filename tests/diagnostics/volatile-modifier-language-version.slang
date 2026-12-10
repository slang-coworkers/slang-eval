// volatile-modifier-language-version.slang

// Tests that a `volatile` modifier on a declaration in Slang source is diagnosed as
// unsupported: a warning before Slang 2026, and an error from Slang 2026 on. Each
// `volatile` keyword is reported once, at the keyword itself, including when several
// declarators share it.

//DIAGNOSTIC_TEST:SIMPLE(diag=WARN):-std 2018 -stage compute -entry main -target hlsl
//DIAGNOSTIC_TEST:SIMPLE(diag=WARN):-std 2025 -stage compute -entry main -target hlsl
//DIAGNOSTIC_TEST:SIMPLE(diag=ERR):-std 2026 -stage compute -entry main -target hlsl -DREMOVED

#if defined(REMOVED)

volatile RWStructuredBuffer<int> outputBuffer;
/*ERR:
^^^^^^^^ error E31227
^^^^^^^^ 'volatile' is unsupported in Slang and is removed in Slang 2026
*/

volatile static int sharedA, sharedB;
/*ERR:
^^^^^^^^ error E31227
^^^^^^^^ is removed in Slang 2026
*/

struct S
{
    volatile int value;
/*ERR:
    ^^^^^^^^ error E31227
    ^^^^^^^^ is removed in Slang 2026
*/
};

int readParam(volatile int x)
//ERR:        ^^^^^^^^ error E31227
//ERR:        ^^^^^^^^ is removed in Slang 2026
{
    return x;
}

[numthreads(1, 1, 1)]
void main(uint3 dispatchThreadID : SV_DispatchThreadID)
{
    volatile int local = 1;
/*ERR:
    ^^^^^^^^ error E31227
    ^^^^^^^^ is removed in Slang 2026
*/
    volatile int first = 2, second = 3;
/*ERR:
    ^^^^^^^^ error E31227
    ^^^^^^^^ is removed in Slang 2026
*/
    outputBuffer[0] = readParam(local) + first + second;
}

#else

volatile RWStructuredBuffer<int> outputBuffer;
/*WARN:
^^^^^^^^ warning E31226
^^^^^^^^ 'volatile' is unsupported in Slang; its semantics are not guaranteed
*/

volatile static int sharedA, sharedB;
/*WARN:
^^^^^^^^ warning E31226
^^^^^^^^ its semantics are not guaranteed
*/

[numthreads(1, 1, 1)]
void main(uint3 dispatchThreadID : SV_DispatchThreadID)
{
    outputBuffer[0] = 1;
}

#endif
