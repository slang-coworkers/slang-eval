// Differentiating through a conversion between arrays of matrices with different layouts
// propagates each element's derivative back to the matching element of the source array.

//TEST:COMPARE_COMPUTE(filecheck-buffer=CHECK):-cpu -output-using-type
//TEST(compute, vulkan):COMPARE_COMPUTE(filecheck-buffer=CHECK):-vk -output-using-type

//TEST_INPUT:ubuffer(data=[0 0 0], stride=4):out,name=outputBuffer
RWStructuredBuffer<float> outputBuffer;

[Differentiable]
float product(float2x3 values[2])
{
    return values[1][0][2] * values[0][1][0];
}

[Differentiable]
func productOfColumnMajor(values : column_major float2x3[2]) -> float
{
    float2x3 converted[2] = values;
    return product(converted);
}

[numthreads(1, 1, 1)]
void computeMain()
{
    column_major float2x3 values[2];
    for (int i = 0; i < 2; ++i)
        for (int r = 0; r < 2; ++r)
            for (int c = 0; c < 3; ++c)
                values[i][r][c] = i * 6 + r * 3 + c;

    var pair = diffPair(values);
    bwd_diff(productOfColumnMajor)(pair, 1.0);

    // The derivative of values[1][0][2] is values[0][1][0], and the reverse.
    // CHECK: 3
    outputBuffer[0] = pair.d[1][0][2];
    // CHECK: 8
    outputBuffer[1] = pair.d[0][1][0];
    // CHECK: 0
    outputBuffer[2] = pair.d[1][1][1];
}
