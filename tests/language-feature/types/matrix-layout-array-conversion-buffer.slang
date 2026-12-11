// A `row_major` / `column_major` array of matrices read from a constant buffer or a structured
// buffer converts to a plain array of the same matrix type, which takes the default layout.

//TEST(compute, vulkan):COMPARE_COMPUTE(filecheck-buffer=CHECK):-vk -output-using-type
//TEST(compute, vulkan):COMPARE_COMPUTE(filecheck-buffer=CHECK):-vk -output-using-type -xslang -matrix-layout-column-major
//TEST:SIMPLE(filecheck=SPIRV):-target spirv -entry computeMain -stage compute
//TEST:SIMPLE(filecheck=HLSL):-target hlsl -entry computeMain -stage compute
//TEST:SIMPLE(filecheck=GLSL):-target glsl -entry computeMain -stage compute
//TEST:SIMPLE(filecheck=METAL):-target metal -entry computeMain -stage compute

// SPIRV: OpEntryPoint
// HLSL: void computeMain(
// GLSL: void main(
// METAL: void computeMain(

// A `row_major float2x3` holds two rows and a `column_major float2x3` three columns; each row or
// column is padded to 16 bytes. Element [i][r][c] holds i * 6 + r * 3 + c, plus 20 in `columns`.
//TEST_INPUT:cbuffer(data=[0.0 1.0 2.0 0.0 3.0 4.0 5.0 0.0 6.0 7.0 8.0 0.0 9.0 10.0 11.0 0.0 20.0 23.0 0.0 0.0 21.0 24.0 0.0 0.0 22.0 25.0 0.0 0.0 26.0 29.0 0.0 0.0 27.0 30.0 0.0 0.0 28.0 31.0 0.0 0.0]):name=Params
cbuffer Params
{
    row_major float2x3 rows[2];
    column_major float2x3 columns[2];
}

struct Element
{
    row_major float2x3 values[2];
}

//TEST_INPUT:ubuffer(data=[0.0 1.0 2.0 0.0 3.0 4.0 5.0 0.0 6.0 7.0 8.0 0.0 9.0 10.0 11.0 0.0], stride=64):name=elements
StructuredBuffer<Element> elements;

//TEST_INPUT:ubuffer(data=[0 0 0 0 0], stride=4):out,name=outputBuffer
RWStructuredBuffer<float> outputBuffer;

// Reads two elements that a transposed or reordered copy would move.
float probe(float2x3 values[2])
{
    return values[1][0][2] * 100 + values[0][1][0];
}

[numthreads(1, 1, 1)]
void computeMain()
{
    // CHECK: 803
    outputBuffer[0] = probe(rows);
    // CHECK: 2823
    outputBuffer[1] = probe(columns);

    float2x3 local[2] = rows;
    // CHECK: 803
    outputBuffer[2] = probe(local);

    local = columns;
    // CHECK: 2823
    outputBuffer[3] = probe(local);

    // CHECK: 803
    outputBuffer[4] = probe(elements[0].values);
}
