// An interface declares an instance method `value()` and a static overload `value(Packed)`,
// both with default bodies. A conforming type that overrides only the instance method must
// get the interface's default body as the witness for the static overload: its instance
// `value()` cannot satisfy that requirement, because the `Packed` argument is not a `Hit`
// that could act as `this` for the instance call.

//TEST(compute):COMPARE_COMPUTE_EX(filecheck-buffer=CHECK):-cpu -compute -shaderobj -output-using-type
//TEST(compute):COMPARE_COMPUTE_EX(filecheck-buffer=CHECK):-vk -compute -shaderobj -output-using-type
//TEST(compute):COMPARE_COMPUTE_EX(filecheck-buffer=CHECK):-cuda -compute -shaderobj -output-using-type
//TEST:SIMPLE(filecheck=SPV):-target spirv-asm -stage compute -entry computeMain -conformance "Hit:IHit=0" -conformance "DefaultHit:IHit=1"

// SPV: OpEntryPoint

struct Packed
{
    uint instance;
    float u;
    float v;
}

interface IHit
{
    static This unpack(Packed p);

    float value() { return 0.0; }

    static float value(Packed p) { return This.unpack(p).value(); }
}

struct Hit : IHit
{
    uint instance;
    float2 uv;

    // `unpack` is not a field-by-field copy, so the expected values also tell the default
    // body apart from a call that reads the `Packed` value as a `Hit`.
    static This unpack(Packed p) { return { p.instance * 10, float2(p.u, p.v) }; }

    override float value() { return float(instance) + uv.x + uv.y; }
}

// A conforming type that keeps the default bodies of both `value` overloads.
struct DefaultHit : IHit
{
    uint instance;

    static This unpack(Packed p) { return { p.instance }; }
}

float valueOfPacked<T : IHit>(Packed p)
{
    return T.value(p);
}

//TEST_INPUT: type_conformance Hit:IHit = 0
//TEST_INPUT: type_conformance DefaultHit:IHit = 1

// One `Packed` value: instance = 3, u = 0.25, v = 0.5.
//TEST_INPUT: set input = ubuffer(data=[3 0x3E800000 0x3F000000], stride=12)
StructuredBuffer<Packed> input;

//TEST_INPUT: set resultBuffer = out ubuffer(data=[0 0 0 0 0], stride=4)
RWStructuredBuffer<float> resultBuffer;

[numthreads(1, 1, 1)]
void computeMain()
{
    let p = input[0];

    // CHECK: 30.75
    resultBuffer[0] = valueOfPacked<Hit>(p);
    // CHECK-NEXT: 0.0
    resultBuffer[1] = valueOfPacked<DefaultHit>(p);
    // CHECK-NEXT: 30.75
    resultBuffer[2] = Hit.value(p);

    // The static overload is also reachable through a dynamically created value.
    // CHECK-NEXT: 30.75
    let hit = createDynamicObject<IHit>(0u, 0u);
    resultBuffer[3] = hit.value(p);
    // CHECK-NEXT: 0.0
    let defaultHit = createDynamicObject<IHit>(1u, 0u);
    resultBuffer[4] = defaultHit.value(p);
}
