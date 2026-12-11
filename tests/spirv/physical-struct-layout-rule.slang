// Storage structs that buffer lowering creates for a std430 pointer or buffer must
// be emitted with std430 offsets and strides. The SPIR-V emitter also computes the
// natural layout of the same structs (for the `Aligned` operand of a whole-struct
// load, and for debug info under `-g`); that must not change their emitted layout.

//TEST:SIMPLE(filecheck=CHECK): -target spirv-asm -entry computeMain -stage compute -profile spirv_1_5
//TEST:SIMPLE(filecheck=CHECK): -target spirv-asm -entry computeMain -stage compute -profile spirv_1_5 -g2
//TEST(compute):COMPARE_COMPUTE_EX(filecheck-buffer=BUF):-vk -emit-spirv-directly -compute -output-using-type

// `uint64_t` makes the alignment 8, so the member that follows an `Inner`
// in `Parent` starts at 32, not at the end of `e` (28).
struct Inner
{
    uint a;
    uint b;
    uint64_t ptr;
    int c;
    int d;
    int e;
};

struct Parent
{
    Inner inner;
    uint after;
};

// std430 aligns `uint3` to 16 bytes, where natural layout aligns it to 4.
struct VecInner
{
    uint a;
    uint3 v;
};

struct VecParent
{
    VecInner inner;
    uint after;
};

// `-g2` embeds this source in the output, so the patterns are anchored at the start
// of a line to keep them from matching their own text.
// CHECK-DAG: {{^}}OpMemberDecorate %Inner_std430 5 Offset 24
// CHECK-DAG: {{^}}OpMemberDecorate %Parent_std430 1 Offset 32
// CHECK-DAG: {{^}}OpMemberDecorate %VecInner_std430 1 Offset 16
// CHECK-DAG: {{^}}OpMemberDecorate %VecParent_std430 1 Offset 32
// CHECK-DAG: {{^}}OpDecorate %_ptr_PhysicalStorageBuffer_Parent_std430 ArrayStride 40
// CHECK-DAG: {{^}}OpDecorate %_ptr_PhysicalStorageBuffer_VecInner_std430 ArrayStride 32
// CHECK-DAG: {{^}}OpDecorate %_ptr_StorageBuffer_VecParent_std430{{(_0)?}} ArrayStride 48
// The stride that `GetDimensions` reports is stored as a constant.
// CHECK-DAG: {{^}}OpStore %{{[0-9A-Za-z_]+}} %uint_48{{$}}

//TEST_INPUT: set p = ubuffer(data=[1 2 3 0 4 5 6 7 8 0], stride=4)
uniform LayoutPtr<Parent, Std430DataLayout> p;

//TEST_INPUT: set q = ubuffer(data=[1 0 0 0 2 3 4 0 5 0 0 0], stride=4)
uniform LayoutPtr<VecParent, Std430DataLayout> q;

//TEST_INPUT: set sb = ubuffer(data=[1 0 0 0 2 3 4 0 5 0 0 0], stride=4)
RWStructuredBuffer<VecParent, Std430DataLayout> sb;

//TEST_INPUT: set outputBuffer = out ubuffer(data=[0 0 0 0 0 0 0], stride=4)
RWStructuredBuffer<uint> outputBuffer;

[numthreads(1, 1, 1)]
void computeMain()
{
    Parent k = *p;
    VecParent m = *q;
    outputBuffer[0] = uint(k.inner.e);
    outputBuffer[1] = k.after;
    outputBuffer[2] = m.inner.v.y;
    outputBuffer[3] = m.after;

    outputBuffer[4] = q->inner.v.z;

    uint count, stride;
    sb.GetDimensions(count, stride);
    outputBuffer[5] = stride;
    outputBuffer[6] = sb[0].after;
}

// BUF: 6
// BUF-NEXT: 8
// BUF-NEXT: 3
// BUF-NEXT: 5
// BUF-NEXT: 4
// BUF-NEXT: 48
// BUF-NEXT: 5
