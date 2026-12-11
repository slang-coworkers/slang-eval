// An array of matrices with an explicit `row_major` or `column_major` layout converts to an array
// of the same matrix type with another layout: as a call argument, as an initializer and in an
// assignment, for nested arrays, and for a sized argument passed to an unsized array parameter.
// The conversion keeps every logical matrix element. With one of the two default layouts the
// source and destination resolve to the same type and the conversion folds away; with the other
// it copies the array element by element.

//TEST(compute):COMPARE_COMPUTE(filecheck-buffer=CHECK):-cpu -output-using-type
//TEST(compute):COMPARE_COMPUTE(filecheck-buffer=CHECK):-cpu -output-using-type -xslang -matrix-layout-column-major
//TEST(compute, vulkan):COMPARE_COMPUTE(filecheck-buffer=CHECK):-vk -output-using-type
//TEST(compute, vulkan):COMPARE_COMPUTE(filecheck-buffer=CHECK):-vk -output-using-type -xslang -matrix-layout-column-major
//TEST(compute):COMPARE_COMPUTE(filecheck-buffer=CHECK):-cuda -output-using-type
//TEST(compute):COMPARE_COMPUTE(filecheck-buffer=CHECK):-cuda -output-using-type -xslang -matrix-layout-column-major

//TEST_INPUT:ubuffer(data=[0 0 0 0 0 0 0 0 0 0], stride=4):out,name=outputBuffer
RWStructuredBuffer<float> outputBuffer;

float pickElement(float2x3 m[2], int index, int row, int column)
{
    return m[index][row][column];
}

float pickNested(float2x3 m[2][2])
{
    return m[1][0][1][2];
}

float pickUnsized(float2x3 m[])
{
    return m[1][1][1];
}

int pickInt(int2x2 m[2])
{
    return m[1][0][1];
}

func pickModern(m: row_major float2x3[2]) -> float
{
    return m[0][1][2];
}

[numthreads(1, 1, 1)]
void computeMain()
{
    row_major float2x3 rowMatrices[2] = {
        float2x3(1, 2, 3, 4, 5, 6),
        float2x3(7, 8, 9, 10, 11, 12),
    };
    column_major float2x3 columnMatrices[2] = {
        float2x3(1, 2, 3, 4, 5, 6),
        float2x3(7, 8, 9, 10, 11, 12),
    };
    row_major float2x3 nestedMatrices[2][2] = {
        { float2x3(1, 2, 3, 4, 5, 6), float2x3(7, 8, 9, 10, 11, 12) },
        { float2x3(13, 14, 15, 16, 17, 18), float2x3(19, 20, 21, 22, 23, 24) },
    };
    column_major int2x2 intMatrices[2] = { int2x2(1, 2, 3, 4), int2x2(5, 6, 7, 8) };
    float2x3 plainMatrices[2] = { float2x3(1, 2, 3, 4, 5, 6), float2x3(7, 8, 9, 10, 11, 12) };

    // CHECK: 9
    outputBuffer[0] = pickElement(rowMatrices, 1, 0, 2);
    // CHECK: 10
    outputBuffer[1] = pickElement(columnMatrices, 1, 1, 0);

    // CHECK: 6
    float2x3 initialized[2] = rowMatrices;
    outputBuffer[2] = initialized[0][1][2];

    // CHECK: 8
    float2x3 assigned[2];
    assigned = columnMatrices;
    outputBuffer[3] = assigned[1][0][1];

    // CHECK: 18
    outputBuffer[4] = pickNested(nestedMatrices);

    // CHECK: 11
    outputBuffer[5] = pickUnsized(rowMatrices);

    // CHECK: 6
    outputBuffer[6] = pickInt(intMatrices);

    // CHECK: 6
    outputBuffer[7] = pickModern(plainMatrices);

    // CHECK: 12
    outputBuffer[8] = pickModern(columnMatrices) + pickElement(rowMatrices, 0, 1, 2);

    // CHECK: 4
    row_major float2x3 sameLayout[2] = rowMatrices;
    outputBuffer[9] = sameLayout[0][1][0];
}
