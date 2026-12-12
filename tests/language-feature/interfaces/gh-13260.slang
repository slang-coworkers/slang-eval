// Regression test for shader-slang/slang#13260.
//
// An interface declares a *default* static overload with the same name as one of
// its instance requirements, and a conforming struct overrides the instance
// method without providing the static overload:
//
//     interface IHit
//     {
//         static This unpack(Packed p);
//         float value() { return 0.0; }
//         static float value(Packed p) { return This.unpack(p).value(); }
//     }
//     struct Hit : IHit { override float value() { ... } }
//
// Witness synthesis used to adapt the instance `Hit.value()` to satisfy the static
// requirement (treating the requirement's first parameter as the receiver), which
// displaced the interface's default implementation and lowered to a call passing a
// `Packed` argument where the instance method expects a `Hit` receiver: invalid
// HLSL/DXIL, and an internal assertion when generating SPIR-V.
//
// The static overload call must instead run the default static body, which
// reconstructs a `Hit` from the packed data and invokes the instance override.
// The same-shape helpers below are controls: a distinct name never collided with
// the instance method, and an out-parameter requirement cannot consume the
// instance method's `this` slot by arity alone.
//
// The bug is a front-end witness-synthesis defect and is target-independent: the
// SPIR-V and HLSL compile-only runs below reproduce the crash without a GPU (they
// only assert that codegen succeeds), while the `-cpu` compute run additionally
// validates the computed value, guarding against silent mis-resolution.

//TEST(compute):COMPARE_COMPUTE(filecheck-buffer=CHECK):-cpu -shaderobj -output-using-type
//TEST:SIMPLE(filecheck=SPV):-target spirv-asm -stage compute -entry computeMain -conformance Hit:IHit=0 -conformance OutHit:IOutValue=1
//TEST:SIMPLE(filecheck=HLSL):-target hlsl -stage compute -entry computeMain -conformance Hit:IHit=0 -conformance OutHit:IOutValue=1

struct Packed
{
    uint instance;
    float2 uv;
}

interface IHit
{
    static This unpack(Packed p);
    float value() { return 0.0; }
    static float value(Packed p) { return This.unpack(p).value(); }
    static float fromPacked(Packed p) { return This.unpack(p).value(); }
}

struct Hit : IHit
{
    uint instance;
    float2 uv;
    static This unpack(Packed p) { return { p.instance, p.uv }; }
    override float value() { return float(instance) + uv.x + uv.y; }
}

// The out-parameter shape of the same requirement, over its own interface so the
// name does not clash with `IHit`'s members.
interface IOutValue
{
    static This unpack(Packed p);
    float value() { return 0.0; }
    static void value(Packed p, out float result) { result = This.unpack(p).value(); }
}

struct OutHit : IOutValue
{
    uint instance;
    float2 uv;
    static This unpack(Packed p) { return { p.instance, p.uv }; }
    override float value() { return float(instance) + uv.x + uv.y; }
}

//TEST_INPUT: type_conformance Hit:IHit = 0
//TEST_INPUT: type_conformance OutHit:IOutValue = 1

//TEST_INPUT:ubuffer(data=[0 0 0 0], stride=4):out,name=outputBuffer
RWStructuredBuffer<float> outputBuffer;

// SPV: OpEntryPoint
// HLSL: void {{.*}}computeMain

[numthreads(1, 1, 1)]
void computeMain()
{
    Packed p;
    p.instance = 3;
    p.uv = float2(1.5, 2.5);

    // The same-name static overload: must run the default static body, which
    // unpacks a `Hit` and calls its instance override (3 + 1.5 + 2.5).
    IHit hit = createDynamicObject<IHit>(0, 0u);
    outputBuffer[0] = hit.value(p);
    // CHECK: 7.0

    // Identical body under a distinct name: never affected by the bug.
    outputBuffer[1] = hit.fromPacked(p);
    // CHECK: 7.0

    // Same name, out-parameter shape: the default body runs here too.
    IOutValue outValue = createDynamicObject<IOutValue>(1, 0u);
    float result = 0.0;
    outValue.value(p, result);
    outputBuffer[2] = result;
    // CHECK: 7.0
}
