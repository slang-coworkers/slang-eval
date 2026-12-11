// On CUDA, a store to a `[format]`-attributed `RWTexture1DArray` or `RWTexture2DArray` whose
// element type differs from its format lowers to the prelude's `surf1DLayeredwrite_convert` or
// `surf2DLayeredwrite_convert`. Those helpers emit the PTX formatted layered surface store
// (`sust.p.a1d` / `sust.p.a2d`), as the non-array helpers emit `sust.p.1d` / `sust.p.2d`, so
// each store below has to survive into the PTX.

//TEST:SIMPLE(filecheck=PTX): -target ptx -entry computeMain -stage compute

[format("r8")] RWTexture1DArray<float> array1D_1;
[format("rg8")] RWTexture1DArray<float2> array1D_2;
[format("rgba8")] RWTexture1DArray<float4> array1D_4;

[format("r8")] RWTexture2DArray<float> array2D_1;
[format("rg16f")] RWTexture2DArray<float2> array2D_2;
[format("rgba8")] RWTexture2DArray<float4> array2D_4;
[format("rgba8i")] RWTexture2DArray<int4> array2D_4i;
[format("rgba16ui")] RWTexture2DArray<uint4> array2D_4u;

[format("rgba8")] RWTexture2D<float4> output2D;

// PTX-DAG: sust.p.a1d.b32.zero [{{.*}}], {%f{{[0-9]+}}};
// PTX-DAG: sust.p.a1d.v2.b32.zero [{{.*}}], {%f{{[0-9]+}}, %f{{[0-9]+}}};
// PTX-DAG: sust.p.a1d.v4.b32.zero [{{.*}}], {%f{{[0-9]+}}, %f{{[0-9]+}}, %f{{[0-9]+}}, %f{{[0-9]+}}};

// PTX-DAG: sust.p.a2d.b32.zero [{{.*}}], {%f{{[0-9]+}}};
// PTX-DAG: sust.p.a2d.v2.b32.zero [{{.*}}], {%f{{[0-9]+}}, %f{{[0-9]+}}};
// PTX-DAG: sust.p.a2d.v4.b32.zero [{{.*}}], {%f{{[0-9]+}}, %f{{[0-9]+}}, %f{{[0-9]+}}, %f{{[0-9]+}}};
// PTX-DAG: sust.p.a2d.v4.b32.zero [{{.*}}], {%r{{[0-9]+}}, %r{{[0-9]+}}, %r{{[0-9]+}}, %r{{[0-9]+}}};
// PTX-DAG: sust.p.a2d.v4.b32.zero [{{.*}}], {%r{{[0-9]+}}, %r{{[0-9]+}}, %r{{[0-9]+}}, %r{{[0-9]+}}};

// PTX-DAG: sust.p.2d.v4.b32.zero

[numthreads(1, 1, 1)]
void computeMain()
{
    array1D_1[uint2(3, 1)] = 0.25;
    array1D_2[uint2(3, 1)] = float2(0.25, 0.5);
    array1D_4[uint2(3, 1)] = float4(0.25, 0.5, 0.75, 1.0);

    array2D_1[uint3(2, 0, 1)] = 0.25;
    array2D_2[uint3(2, 0, 1)] = float2(0.25, 0.5);
    array2D_4[uint3(2, 0, 1)] = float4(0.25, 0.5, 0.75, 1.0);
    array2D_4i[uint3(2, 0, 1)] = int4(1, -1, 2, -3);
    array2D_4u[uint3(2, 0, 1)] = uint4(4, 1, 2, 3);

    output2D[uint2(2, 0)] = float4(0.25, 0.5, 0.75, 1.0);
}
