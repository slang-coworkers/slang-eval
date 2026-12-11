// A `row_major` or `column_major` array of matrices read from a constant buffer, from a struct
// field in a constant buffer, or from a structured buffer element converts to a plain array of the
// same matrix type, as a call argument and as an initializer, and keeps its logical elements.

//TEST(compute):COMPARE_COMPUTE(filecheck-buffer=CHECK):-cpu -output-using-type
//TEST(compute, vulkan):COMPARE_COMPUTE(filecheck-buffer=CHECK):-vk -output-using-type
//TEST(compute, vulkan):COMPARE_COMPUTE(filecheck-buffer=CHECK):-vk -output-using-type -xslang -matrix-layout-column-major
//TEST(compute):COMPARE_COMPUTE(filecheck-buffer=CHECK):-cuda -output-using-type

// The vertex shader is the skinning pattern that uses the conversion most often; it compiles for
// every source-level target under both default layouts.
//TEST:SIMPLE(filecheck=SPIRV):-target spirv -entry vertexMain -stage vertex
//TEST:SIMPLE(filecheck=SPIRV):-target spirv -entry vertexMain -stage vertex -matrix-layout-column-major
//TEST:SIMPLE(filecheck=HLSL):-target hlsl -entry vertexMain -stage vertex
//TEST:SIMPLE(filecheck=HLSL):-target hlsl -entry vertexMain -stage vertex -matrix-layout-column-major
//TEST:SIMPLE(filecheck=GLSL):-target glsl -entry vertexMain -stage vertex
//TEST:SIMPLE(filecheck=GLSL):-target glsl -entry vertexMain -stage vertex -matrix-layout-column-major
//TEST:SIMPLE(filecheck=METAL):-target metal -entry vertexMain -stage vertex
//TEST:SIMPLE(filecheck=METAL):-target metal -entry vertexMain -stage vertex -matrix-layout-column-major

// SPIRV: OpEntryPoint Vertex
// HLSL: SV_POSITION
// GLSL: gl_Position
// METAL: vertex

struct Bones
{
    row_major float4x4 m[2];
}

//TEST_INPUT:cbuffer(data=[1.0 2.0 3.0 4.0 5.0 6.0 7.0 8.0 9.0 10.0 11.0 12.0 13.0 14.0 15.0 16.0 17.0 18.0 19.0 20.0 21.0 22.0 23.0 24.0 25.0 26.0 27.0 28.0 29.0 30.0 31.0 32.0 33.0 34.0 35.0 36.0 37.0 38.0 39.0 40.0 41.0 42.0 43.0 44.0 45.0 46.0 47.0 48.0 49.0 50.0 51.0 52.0 53.0 54.0 55.0 56.0 57.0 58.0 59.0 60.0 61.0 62.0 63.0 64.0]):name=Skin
cbuffer Skin
{
    row_major float4x4 bones[2];
    Bones nested;
}

cbuffer ColumnSkin
{
    column_major float4x4 columnBones[2];
}

//TEST_INPUT:ubuffer(data=[1.0 2.0 3.0 4.0 5.0 6.0 7.0 8.0 9.0 10.0 11.0 12.0 13.0 14.0 15.0 16.0 17.0 18.0 19.0 20.0 21.0 22.0 23.0 24.0 25.0 26.0 27.0 28.0 29.0 30.0 31.0 32.0], stride=128):name=boneBuffer
StructuredBuffer<Bones> boneBuffer;

//TEST_INPUT:ubuffer(data=[0 0 0 0 0], stride=4):out,name=outputBuffer
RWStructuredBuffer<float> outputBuffer;

float pick(float4x4 b[2], int index, int row, int column)
{
    return b[index][row][column];
}

float3 skin(float4x4 b[2], uint i, float3 p)
{
    return mul(float4(p, 1), b[i]).xyz;
}

[shader("vertex")]
float4 vertexMain(float3 p: POSITION, uint i: BLENDINDICES) : SV_Position
{
    float4x4 local[2] = columnBones;
    return float4(skin(bones, i, p) + skin(columnBones, i, p) + local[i][0].xyz, 1);
}

[numthreads(1, 1, 1)]
void computeMain()
{
    // CHECK: 28
    outputBuffer[0] = pick(bones, 1, 2, 3);

    // CHECK: 18
    float4x4 local[2] = bones;
    outputBuffer[1] = local[1][0][1];

    // CHECK: 64
    float4x4 fromField[2] = nested.m;
    outputBuffer[2] = fromField[1][3][3];

    // CHECK: 7
    outputBuffer[3] = pick(boneBuffer[0].m, 0, 1, 2);

    // CHECK: 22
    outputBuffer[4] = skin(bones, 1, float3(0, 1, 0)).y - skin(bones, 1, float3(0, 0, 0)).y;
}
