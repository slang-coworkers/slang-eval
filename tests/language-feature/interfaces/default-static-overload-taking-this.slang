// A static requirement whose first parameter is `This` can be satisfied by an instance
// method of the same name, called on that first argument. Such a method must still be
// able to act as the witness, both when the requirement has no default body and when it
// has one and the instance method is marked `override`. A type with no method of that
// name keeps the interface's default body.

//TEST(compute):COMPARE_COMPUTE_EX(filecheck-buffer=CHECK):-cpu -compute -shaderobj -output-using-type
//TEST(compute):COMPARE_COMPUTE_EX(filecheck-buffer=CHECK):-vk -compute -shaderobj -output-using-type

interface IScale
{
    static float scale(This v, float k);
}

interface IHit
{
    static float value(This h) { return 100.0; }
}

struct Hit : IHit, IScale
{
    float x;

    // Satisfies the static `IHit.value` through the instance method.
    override float value() { return x; }

    // Satisfies the static `IScale.scale`, which has no default body.
    float scale(float k) { return x * k; }
}

// A conforming type that keeps the default body of the static `value`.
struct DefaultHit : IHit
{
    float x;
}

// A conforming type that declares the static `value` itself.
struct ExplicitHit : IHit
{
    float x;

    override static float value(This h) { return -h.x; }
}

float staticValue<T : IHit>(T h)
{
    return T.value(h);
}

float staticScale<T : IScale>(T v, float k)
{
    return T.scale(v, k);
}

//TEST_INPUT: set resultBuffer = out ubuffer(data=[0 0 0 0], stride=4)
RWStructuredBuffer<float> resultBuffer;

[numthreads(1, 1, 1)]
void computeMain()
{
    Hit hit = { 3.0 };
    DefaultHit defaultHit = { 4.0 };
    ExplicitHit explicitHit = { 5.0 };

    // CHECK: 3.0
    resultBuffer[0] = staticValue<Hit>(hit);
    // CHECK-NEXT: 6.0
    resultBuffer[1] = staticScale<Hit>(hit, 2.0);
    // CHECK-NEXT: 100.0
    resultBuffer[2] = staticValue<DefaultHit>(defaultHit);
    // CHECK-NEXT: -5.0
    resultBuffer[3] = staticValue<ExplicitHit>(explicitHit);
}
