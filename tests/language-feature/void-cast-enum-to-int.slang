// Language feature test: `(void)` cast of an enum-tag conversion result
//
// An explicit enum-to-int cast whose result is explicitly discarded with
// `(void)` must compile on every target, including the direct SPIR-V
// emitter. Both casts lower to IR that no backend may choke on: the
// enum-to-int cast lowers through the enum type lowering pass, and the
// `(void)` cast resolves to the builtin `void.__init(T)`, which lowers to
// the canonical void value rather than a cast instruction that no emit
// backend handles.

//TEST:SIMPLE(filecheck=CHECK_SPIRV):-target spirv-asm -entry computeMain -stage compute
//TEST:SIMPLE(filecheck=CHECK_SPIRV):-target spirv-asm -entry computeMain -stage compute -emit-spirv-directly
//TEST:SIMPLE(filecheck=CHECK_HLSL):-target hlsl -entry computeMain -stage compute
//TEST:COMPARE_COMPUTE(filecheck-buffer=CHECK_BUF):-cpu -output-using-type

//TEST_INPUT:ubuffer(data=[0 0 0 0], count=4, stride=4):out,name=outputBuffer
RWStructuredBuffer<int> outputBuffer;

enum Color : int
{
    Red = 1,
    Green = 2,
    Blue = 3
}

// Compilation success checks:
// CHECK_SPIRV: OpEntryPoint
// CHECK_HLSL: void computeMain

// The tag values 0..3 pass through the int -> enum -> int round trip
// unchanged, and the `(void)` cast discards `x` without disturbing them.
// CHECK_BUF: type: int32_t
// CHECK_BUF: 0
// CHECK_BUF: 1
// CHECK_BUF: 2
// CHECK_BUF: 3

[shader("compute")]
[numthreads(4, 1, 1)]
void computeMain(uint3 dispatchThreadID : SV_DispatchThreadID)
{
    // Build a runtime enum value (not a constant-foldable one) so the
    // enum-to-int cast is real work in the IR.
    Color c = Color(dispatchThreadID.x);
    int x = int(c);
    (void)x;

    outputBuffer[dispatchThreadID.x] = x;
}
