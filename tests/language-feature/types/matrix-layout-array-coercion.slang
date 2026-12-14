// An array of matrices with an explicit `row_major`/`column_major` layout can
// be passed or assigned to a plain array of the same matrix type, exactly like
// a single matrix always could. Matrix layout is a property of storage, not of
// values, so the conversion leaves every element intact.

// Compile-only over the four targets: the cbuffer, struct-field and
// StructuredBuffer forms of the conversion.
//TEST:SIMPLE(filecheck=SPV): -target spirv-asm -profile vs_6_0 -entry vertexMain
//TEST:SIMPLE(filecheck=CHECK_HLSL): -target hlsl -profile vs_6_0 -entry vertexMain
//TEST:SIMPLE(filecheck=CHECK_GLSL): -target glsl -entry vertexMain -stage vertex
//TEST:SIMPLE(filecheck=CHECK_METAL): -target metal -entry vertexMain -stage vertex
// SPV: OpEntryPoint Vertex %vertexMain
// CHECK_HLSL: takePlain_0(
// CHECK_GLSL: takePlain_0(
// CHECK_METAL: vertexMain(

// Value-level: the conversion preserves values (it must not transpose).
//TEST(compute):COMPARE_COMPUTE(filecheck-buffer=CHECK): -cpu -compute -output-using-type

//TEST_INPUT: set outputBuffer = out ubuffer(data=[0 0 0 0 0], stride=4)

struct SkinData
{
    row_major float4x4 m[2];
};

cbuffer Skin
{
    row_major float4x4 bones[2];
    column_major float4x4 bonesColumnMajor[2];
    SkinData pose;
}

StructuredBuffer<SkinData> skinData;

RWStructuredBuffer<float> outputBuffer;

float4x4 takePlain(float4x4 b[2], uint i)
{
    return b[i];
}

float4x4 takePlainUnsized(float4x4 b[], uint i)
{
    return b[i];
}

func takePlainModern(m: row_major float2x3[2]) -> float2x3
{
    return m[1];
}

[shader("vertex")]
float4 vertexMain(float3 p : POSITION, uint i : BLENDINDICES) : SV_Position
{
    float4x4 fromCbuffer[2] = bones;
    float4x4 fromColumnMajor[2] = bonesColumnMajor;
    float4x4 fromStructField[2] = pose.m;
    float4x4 fromResource[2] = skinData[0].m;
    float4x4 viaParam = takePlain(bones, i);
    float4x4 viaUnsizedParam = takePlainUnsized(bones, i);
    row_major float4x4 sameQualifier[2] = bones;
    float4x4 scalarForm = bones[1];
    float4 acc = viaParam[0] + viaUnsizedParam[1] + fromCbuffer[0][0] + fromColumnMajor[1][1] +
                 fromStructField[0][2] + fromResource[1][0] + scalarForm[2] + sameQualifier[0][3];
    return float4(acc.xyz, p.x);
}

[shader("compute")]
[numthreads(1, 1, 1)]
void computeMain()
{
    row_major float2x3 rm[2] = { float2x3(1, 2, 3, 4, 5, 6), float2x3(7, 8, 9, 10, 11, 12) };

    float2x3 plain[2] = rm;
    // CHECK: 2.0
    outputBuffer[0] = plain[0][0][1];
    // CHECK: 11.0
    outputBuffer[1] = plain[1][1][1];

    row_major float2x3 back[2] = plain;
    // CHECK: 6.0
    outputBuffer[2] = back[0][1][2];

    float2x3 viaParam = takePlainModern(plain);
    // CHECK: 9.0
    outputBuffer[3] = viaParam[0][2];

    // Nested arrays recurse element-wise.
    row_major float2x3 nestedSource[2][2] = { { rm[0], rm[1] }, { rm[1], rm[0] } };
    float2x3 nestedPlain[2][2] = nestedSource;
    // CHECK: 11.0
    outputBuffer[4] = nestedPlain[1][0][1][1];
}
