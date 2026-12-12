// A mesh or amplification entry point declares [numthreads] exactly like a compute
// entry point, so its reflection JSON must report the threadgroup size. Reflection is
// the only reliable source for it: Metal 4 reports zero for a mesh threadgroup size
// that came from the shader attribute, not from the pipeline descriptor.

//TEST:REFLECTION(filecheck=CHECK_MESH): -target spirv -stage mesh -entry meshMain
//TEST:REFLECTION(filecheck=CHECK_AMP): -target spirv -stage amplification -entry amplificationMain

struct Vertex
{
    float4 position : SV_Position;
};

struct MeshPayload
{
    uint data;
};

[shader("mesh")]
[numthreads(32, 2, 1)]
[outputtopology("triangle")]
void meshMain(out vertices Vertex verts[3], out indices uint3 tris[1])
{
    verts[0].position = float4(0.0, -0.5, 0.0, 1.0);
    verts[1].position = float4(0.5, 0.5, 0.0, 1.0);
    verts[2].position = float4(-0.5, 0.5, 0.0, 1.0);
    tris[0] = uint3(0, 1, 2);
    SetMeshOutputCounts(3, 1);
}

[shader("amplification")]
[numthreads(4, 1, 1)]
void amplificationMain()
{
    MeshPayload payload;
    payload.data = 1;
    DispatchMesh(1, 1, 1, payload);
}

//CHECK_MESH: "name": "meshMain",
//CHECK_MESH: "stage": "mesh",
//CHECK_MESH: "threadGroupSize": [32, 2, 1]

//CHECK_AMP: "name": "amplificationMain",
//CHECK_AMP: "stage": "amplification",
//CHECK_AMP: "threadGroupSize": [4, 1, 1]
