//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK):-target spirv -entry main -stage compute

// Arrays of matrices convert when their matrices differ only in layout. Arrays of a different
// length, or whose matrices differ in shape or element type, still do not convert.

cbuffer Params
{
    row_major float4x4 bones[2];
}

RWStructuredBuffer<float> outputBuffer;

[numthreads(1, 1, 1)]
void main()
{
    float4x4 longer[3] = bones;
    //CHECK:             ^^^^^ type mismatch in expression
    //CHECK:             ^^^^^ expected an expression of type 'matrix<float,4,4>[3]', got 'matrix<float,4,4>[2]'

    float4x3 otherShape[2] = bones;
    //CHECK:                 ^^^^^ type mismatch in expression
    //CHECK:                 ^^^^^ expected an expression of type 'matrix<float,4,3>[2]', got 'matrix<float,4,4>[2]'

    half4x4 otherElement[2] = bones;
    //CHECK:                  ^^^^^ type mismatch in expression
    //CHECK:                  ^^^^^ expected an expression of type 'matrix<half,4,4>[2]', got 'matrix<float,4,4>[2]'

    outputBuffer[0] = longer[0][0][0] + otherShape[0][0][0] + otherElement[0][0][0];
}
