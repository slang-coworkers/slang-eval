//TEST:REFLECTION(filecheck=CHECK): -target hlsl -profile lib_6_8 -experimental-feature -no-codegen
import experimental.workgraph;

// Broadcasting and coalescing node entry points declare their thread group size
// with `[numthreads]`, and the reflection JSON reports it as it does for compute.
// A thread-launch node has no `[numthreads]` and reports its implicit size 1x1x1.

struct GridData
{
    uint3 grid : SV_DispatchGrid;
};

struct Record
{
    uint value;
};

[shader("node")]
[NodeLaunch("broadcasting")]
[NodeDispatchGrid(1, 1, 1)]
[numthreads(4, 2, 1)]
void broadcastMain(DispatchNodeInputRecord<GridData> input)
{
}

[shader("node")]
[NodeLaunch("coalescing")]
[numthreads(16, 1, 1)]
void coalesceMain([MaxRecords(4)] GroupNodeInputRecords<Record> input)
{
}

[shader("node")]
[NodeLaunch("thread")]
void threadMain(ThreadNodeInputRecord<Record> input)
{
}

//CHECK: "name": "broadcastMain",
//CHECK-NEXT: "stage": "node",
//CHECK: "threadGroupSize": [4, 2, 1]

//CHECK: "name": "coalesceMain",
//CHECK-NEXT: "stage": "node",
//CHECK: "threadGroupSize": [16, 1, 1]

//CHECK: "name": "threadMain",
//CHECK-NEXT: "stage": "node",
//CHECK: "threadGroupSize": [1, 1, 1]
