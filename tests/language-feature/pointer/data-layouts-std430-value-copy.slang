// A whole-struct value copy through a `LayoutPtr` must not change the std430
// layout of the storage struct. `Inner` ends at byte 28 and contains a
// `uint64_t` member, so the std430 stride of `Inner` must round up to its
// 8-byte alignment: 32. `Parent.after` therefore has to be placed at offset
// 32, not 28.

//TEST:SIMPLE(filecheck=CHECK):-emit-spirv-directly -target spirv-asm -entry computeMain -stage compute

struct Inner
{
    uint     a; // @  0
    uint     b; // @  4
    uint64_t ptr; // @  8
    int      c; // @ 16
    int      d; // @ 20
    int      e; // @ 24
    // Declared end = 28 bytes; std430 stride = ceil(28 / 8) * 8 = 32.
};

struct Parent
{
    Inner inner; // @  0
    uint  after; // @ 32
};

cbuffer Params
{
    LayoutPtr<Parent, Std430DataLayout> parent;
}

[numthreads(1, 1, 1)]
void computeMain()
{
    // Reading the whole struct into a local variable emits a load of the
    // storage struct, and that load must not affect the layout that gets
    // emitted for `Parent_std430` and `Inner_std430`.
    Parent value = *parent;
    parent.after = uint(value.inner.e) + 1u;
}

// CHECK: OpMemberDecorate %Inner_std430 0 Offset 0
// CHECK: OpMemberDecorate %Inner_std430 1 Offset 4
// CHECK: OpMemberDecorate %Inner_std430 2 Offset 8
// CHECK: OpMemberDecorate %Inner_std430 3 Offset 16
// CHECK: OpMemberDecorate %Inner_std430 4 Offset 20
// CHECK: OpMemberDecorate %Inner_std430 5 Offset 24
// CHECK: OpMemberDecorate %Parent_std430 0 Offset 0
// CHECK: OpMemberDecorate %Parent_std430 1 Offset 32
