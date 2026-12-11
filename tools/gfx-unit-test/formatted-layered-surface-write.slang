// formatted-layered-surface-write.slang

// Format-converting stores to layered (array) RWTextures. Each store targets one texel of one
// layer; the host reads every layer back and checks that only that texel changed.

[format("rgba8")]
RWTexture1DArray<float4> tex1DArray;

[format("rgba8")]
RWTexture2DArray<float4> tex2DArray;

[format("rg8")]
RWTexture2DArray<float2> tex2DArrayRG;

[format("r8")]
RWTexture2DArray<float> tex2DArrayR;

[format("rgba8i")]
RWTexture2DArray<int4> tex2DArrayInt;

[shader("compute")]
[numthreads(1, 1, 1)]
void computeMain()
{
    tex1DArray[uint2(3, 1)] = float4(0.2, 0.4, 0.6, 1.0);
    tex2DArray[uint3(2, 1, 2)] = float4(0.2, 0.4, 0.6, 1.0);
    tex2DArrayRG[uint3(1, 0, 1)] = float2(0.4, 0.6);
    tex2DArrayR[uint3(3, 1, 1)] = 0.2;
    tex2DArrayInt[uint3(0, 1, 2)] = int4(1, -2, 3, -4);
}
