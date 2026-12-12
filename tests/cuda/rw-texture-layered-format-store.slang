//TEST:SIMPLE(filecheck=CUDA): -stage compute -entry computeMain -target cuda
//TEST:SIMPLE(filecheck=PTX): -stage compute -entry computeMain -target ptx

// A formatted (non-raw) store to a layered RWTexture must reach the target. Both layered
// `_convert` entry points used to be empty prelude stubs, so these stores compiled with no
// diagnostic and were silently dropped from the PTX, while the same store to a non-array
// RWTexture worked. The `-target cuda` lane checks the kernel goes through the converting
// surface writes; the `-target ptx` lane compiles the emitted CUDA through NVRTC and checks
// the formatted layered stores survive to the PTX. The PTX lane auto-skips on tiers without
// NVRTC (like the `-target ptx` arms in tests/cuda/noinline.slang).

[format("rgba8")]
RWTexture2DArray<float4> outputArray;

[format("rgba8")]
RWTexture1DArray<float4> outputArray1D;

[format("rgba8")]
RWTexture2D<float4> output2D;

[shader("compute")]
[numthreads(1, 1, 1)]
void computeMain()
{
    outputArray[uint3(0, 0, 1)] = float4(0.25, 0.5, 0.75, 1.0);
    outputArray1D[uint2(0, 1)] = float4(0.25, 0.5, 0.75, 1.0);
    output2D[uint2(0, 0)] = float4(0.25, 0.5, 0.75, 1.0);
}

// The kernel's layered stores go through the converting surface writes, with an
// element-indexed (not byte-indexed) x coordinate.
//CUDA: surf2DLayeredwrite_convert<float4
//CUDA: surf1DLayeredwrite_convert<float4
// The plain 2D store keeps its already-working converting write.
//CUDA: surf2Dwrite_convert<float4

// The PTX must contain the layered formatted stores, not drop them.
//PTX: sust.p.a2d
//PTX: sust.p.a1d
//PTX: sust.p.2d
