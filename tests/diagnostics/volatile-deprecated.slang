// Test that the `volatile` modifier compiles without a diagnostic in legacy Slang,
// is deprecated in Slang 2025, is rejected in Slang 2026, and remains available
// to GLSL input, where it is a memory qualifier.

//TEST:SIMPLE(filecheck=NODIAG): -std legacy -stage compute -entry computeMain -target hlsl -DSTD=0
//DIAGNOSTIC_TEST:SIMPLE(diag=WARN): -std 2025 -stage compute -entry computeMain -target hlsl -DSTD=2025
//DIAGNOSTIC_TEST:SIMPLE(diag=ERR): -std 2026 -stage compute -entry computeMain -target hlsl -DSTD=2026
//TEST:SIMPLE(filecheck=NODIAG): -std 2026 -allow-glsl -stage compute -entry computeMain -target hlsl -DSTD=0

#if STD == 2026

static volatile int counter;
//ERR: ^^^^^^^^ 'volatile' is not supported
//ERR: ^^^^^^^^ the 'volatile' modifier is not supported in Slang 2026 and later; use 'Atomic<T>' or memory barriers instead.

#elif STD == 2025

static volatile int counter;
//WARN:^^^^^^^^ 'volatile' is deprecated
//WARN:^^^^^^^^ the 'volatile' modifier is deprecated and will be removed in Slang 2026; use 'Atomic<T>' or memory barriers instead.

#else

static volatile int counter;

#endif

//NODIAG: result code = 0
//NODIAG-NEXT: standard error = {
//NODIAG-NEXT: }

RWStructuredBuffer<int> output;

[numthreads(1, 1, 1)]
void computeMain()
{
    counter = 1;
    output[0] = counter;
}
