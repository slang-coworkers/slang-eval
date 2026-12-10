// modifier-not-allowed-on-type.slang

// Tests that a declaration modifier written in a position that only accepts a type,
// such as a generic argument or a cast, is reported once, at the modifier keyword, as a
// modifier that is not allowed there, and that the type expression still checks as the
// unmodified type.

//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK):-stage compute -entry main -target hlsl
//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK):-std 2026 -stage compute -entry main -target hlsl

RWStructuredBuffer<int> outputBuffer;

RWStructuredBuffer<static int> staticBuffer;
//CHECK:           ^^^^^^ error E31201
//CHECK:           ^^^^^^ modifier 'static' is not allowed here.

RWStructuredBuffer<globallycoherent int> globallyCoherentBuffer;
//CHECK:           ^^^^^^^^^^^^^^^^ error E31201
//CHECK:           ^^^^^^^^^^^^^^^^ modifier 'globallycoherent' is not allowed here.

RWStructuredBuffer<coherent int> coherentBuffer;
//CHECK:           ^^^^^^^^ error E31201
//CHECK:           ^^^^^^^^ modifier 'coherent' is not allowed here.

RWStructuredBuffer<volatile int> volatileBuffer;
//CHECK:           ^^^^^^^^ error E31201
//CHECK:           ^^^^^^^^ modifier 'volatile' is not allowed here.

T identity<T>(T value)
{
    return value;
}

[numthreads(1, 1, 1)]
void main(uint3 dispatchThreadID : SV_DispatchThreadID)
{
    int value = 1;
    vector<volatile int, 2> pair = vector<int, 2>(value, value);
//CHECK:   ^^^^^^^^ error E31201
//CHECK:   ^^^^^^^^ modifier 'volatile' is not allowed here.
    outputBuffer[0] = (precise int)value + pair.x;
//CHECK:               ^^^^^^^ error E31201
//CHECK:               ^^^^^^^ modifier 'precise' is not allowed here.
    outputBuffer[1] = (identity<volatile int>(value) + 2);
//CHECK:                        ^^^^^^^^ error E31201
//CHECK:                        ^^^^^^^^ modifier 'volatile' is not allowed here.
}
