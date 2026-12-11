//TEST:REFLECTION(filecheck=CHECK): -target spirv -no-codegen

// Mesh and amplification entry points declare their thread group size with
// `[numthreads]`, and the reflection JSON reports it as it does for compute.
// A fragment entry point does not run as a thread group and has no size.

struct Vertex
{
    float4 position : SV_Position;
};

struct Payload
{
    uint value;
};

[shader("mesh")]
[numthreads(32, 2, 1)]
[outputtopology("triangle")]
void meshMain(out vertices Vertex verts[3], out indices uint3 tris[1])
{
    SetMeshOutputCounts(3, 1);
}

[shader("amplification")]
[numthreads(8, 4, 2)]
void ampMain()
{
    Payload p;
    p.value = 0;
    DispatchMesh(1, 1, 1, p);
}

[shader("fragment")]
float4 fragMain() : SV_Target
{
    return float4(1, 0, 0, 1);
}

//CHECK: "name": "meshMain",
//CHECK-NEXT: "stage": "mesh",
//CHECK: "threadGroupSize": [32, 2, 1]

//CHECK: "name": "ampMain",
//CHECK-NEXT: "stage": "amplification",
//CHECK: "threadGroupSize": [8, 4, 2]

//CHECK: "name": "fragMain",
//CHECK-NEXT: "stage": "fragment",
//CHECK-NOT: "threadGroupSize"
