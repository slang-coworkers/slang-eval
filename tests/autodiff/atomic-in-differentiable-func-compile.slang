// Differentiated functions that use the `Interlocked*` atomics on structured buffer,
// byte-address buffer, `groupshared` and texture memory, and the `Atomic<T>` members,
// compile for SPIR-V, HLSL, GLSL, Metal and CUDA. Each atomic is a non-differentiable side
// effect that stays in the primal computation, so the forward derivative keeps it.

//TEST:SIMPLE(filecheck=SPIRV): -target spirv -stage compute -entry computeMain
//TEST:SIMPLE(filecheck=HLSL): -target hlsl -stage compute -entry computeMain
//TEST:SIMPLE(filecheck=GLSL): -target glsl -stage compute -entry computeMain
//TEST:SIMPLE(filecheck=METAL): -target metal -stage compute -entry computeMain
//TEST:SIMPLE(filecheck=CUDA): -target cuda -stage compute -entry computeMain

RWStructuredBuffer<float> floatBuffer;
RWStructuredBuffer<uint> counters;
RWStructuredBuffer<Atomic<uint>> atomicCounters;
RWByteAddressBuffer byteCounters;
RWTexture2D<uint> counterTexture;
groupshared uint sharedCounters[2];

[Differentiable]
float addWithoutOriginal(float x)
{
    InterlockedAdd(counters[0], 1u);
    return x * x;
}

[Differentiable]
float addWithOriginal(float x)
{
    uint original;
    InterlockedAdd(counters[1], 2u, original);
    return x * float(original);
}

[Differentiable]
float compareExchange(float x)
{
    uint original;
    InterlockedCompareExchange(counters[2], 0u, 1u, original);
    return x * float(original + 1u);
}

[Differentiable]
float byteAddressAtomics(float x)
{
    uint original;
    byteCounters.InterlockedAdd(0, 1u);
    byteCounters.InterlockedMax(4, 3u, original);
    return x * float(original);
}

[Differentiable]
float groupsharedAtomics(float x)
{
    InterlockedAdd(sharedCounters[0], 1u);
    InterlockedMax(sharedCounters[1], 3u);
    return x * x;
}

[Differentiable]
float textureAtomic(float x)
{
    uint original;
    InterlockedAdd(counterTexture[uint2(0, 0)], 1u, original);
    return x * float(original);
}

[Differentiable]
float atomicInLoop(float x)
{
    float result = x;
    for (uint i = 0; i < 4; i++)
    {
        uint original;
        InterlockedAdd(counters[3], 1u, original);
        result = result * x + float(original);
    }
    return result;
}

[Differentiable]
float atomicMembers(float x)
{
    atomicCounters[0].store(1);
    atomicCounters[0].or(6);
    atomicCounters[0].and(5);
    atomicCounters[0].xor(1);
    atomicCounters[0].increment();
    atomicCounters[0].decrement();
    atomicCounters[0].max(9);
    atomicCounters[0].min(8);
    atomicCounters[0].sub(2);
    atomicCounters[0].exchange(7);
    atomicCounters[0].compareExchange(7, 9);
    return x * float(atomicCounters[0].load());
}

[Differentiable]
float noDiffAtomic(float x)
{
    no_diff(InterlockedAdd(counters[0], 1u));
    return x * x;
}

[shader("compute")]
[numthreads(1, 1, 1)]
void computeMain()
{
    float x = floatBuffer[0];

    floatBuffer[1] = fwd_diff(addWithoutOriginal)(diffPair(x, 1.0)).d;
    floatBuffer[2] = fwd_diff(addWithOriginal)(diffPair(x, 1.0)).d;
    floatBuffer[3] = fwd_diff(compareExchange)(diffPair(x, 1.0)).d;
    floatBuffer[4] = fwd_diff(groupsharedAtomics)(diffPair(x, 1.0)).d;
    floatBuffer[5] = fwd_diff(textureAtomic)(diffPair(x, 1.0)).d;
    floatBuffer[6] = fwd_diff(noDiffAtomic)(diffPair(x, 1.0)).d;
    floatBuffer[7] = fwd_diff(atomicMembers)(diffPair(x, 1.0)).d;
    floatBuffer[8] = fwd_diff(byteAddressAtomics)(diffPair(x, 1.0)).d;

    var a = diffPair(x);
    bwd_diff(addWithoutOriginal)(a, 1.0);
    var b = diffPair(x);
    bwd_diff(addWithOriginal)(b, 1.0);
    var c = diffPair(x);
    bwd_diff(compareExchange)(c, 1.0);
    var d = diffPair(x);
    bwd_diff(groupsharedAtomics)(d, 1.0);
    var e = diffPair(x);
    bwd_diff(textureAtomic)(e, 1.0);
    var f = diffPair(x);
    bwd_diff(atomicInLoop)(f, 1.0);
    var g = diffPair(x);
    bwd_diff(noDiffAtomic)(g, 1.0);
    var h = diffPair(x);
    bwd_diff(atomicMembers)(h, 1.0);
    var i = diffPair(x);
    bwd_diff(byteAddressAtomics)(i, 1.0);
    floatBuffer[9] = a.d + b.d + c.d + d.d + e.d + f.d + g.d + h.d + i.d;
}

// SPIRV: OpEntryPoint
// SPIRV-DAG: OpAtomicIAdd
// SPIRV-DAG: OpAtomicCompareExchange
// SPIRV-DAG: OpAtomicUMax
// SPIRV-DAG: OpAtomicOr
// SPIRV-DAG: OpAtomicLoad
// SPIRV-DAG: OpImageTexelPointer

// The loop's atomic is used only through `bwd_diff`, so it appears only in the primal
// computation of the backward derivative.
// HLSL: InterlockedAdd(counters_0[int(3)]
// Each forward derivative keeps the atomics of its function.
// HLSL-LABEL: DiffPair_float_0 s_fwd_addWithoutOriginal_0(
// HLSL: InterlockedAdd(counters_0[int(0)]
// HLSL-LABEL: DiffPair_float_0 s_fwd_addWithOriginal_0(
// HLSL: InterlockedAdd(counters_0[int(1)]
// HLSL-LABEL: DiffPair_float_0 s_fwd_compareExchange_0(
// HLSL: InterlockedCompareExchange(counters_0[int(2)]
// HLSL-LABEL: DiffPair_float_0 s_fwd_groupsharedAtomics_0(
// HLSL: InterlockedAdd(sharedCounters_0[int(0)]
// HLSL: InterlockedMax(sharedCounters_0[int(1)]
// HLSL-LABEL: DiffPair_float_0 s_fwd_textureAtomic_0(
// HLSL: InterlockedAdd(counterTexture_0
// HLSL-LABEL: DiffPair_float_0 s_fwd_noDiffAtomic_0(
// HLSL: InterlockedAdd(counters_0[int(0)]
// HLSL-LABEL: DiffPair_float_0 s_fwd_atomicMembers_0(
// HLSL: InterlockedOr(atomicCounters_0[int(0)]
// HLSL: InterlockedCompareExchange(atomicCounters_0[int(0)]
// HLSL-LABEL: DiffPair_float_0 s_fwd_byteAddressAtomics_0(
// HLSL: byteCounters_0.InterlockedAdd(
// HLSL: byteCounters_0.InterlockedMax(
// HLSL-LABEL: void computeMain()

// GLSL-DAG: atomicAdd
// GLSL-DAG: atomicCompSwap
// GLSL-DAG: atomicMax
// GLSL-DAG: atomicOr
// GLSL-DAG: imageAtomicAdd
// GLSL: main

// METAL-DAG: atomic_fetch_add_explicit
// METAL-DAG: atomic_compare_exchange_weak_explicit
// METAL-DAG: atomic_fetch_max_explicit
// METAL-DAG: atomic_fetch_or_explicit
// METAL: computeMain

// CUDA-DAG: atomicAdd
// CUDA-DAG: atomicCAS
// CUDA-DAG: atomicMax
// CUDA-DAG: atomicOr
// CUDA: computeMain
