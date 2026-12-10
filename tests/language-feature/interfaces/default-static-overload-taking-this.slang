// A static requirement whose first parameter is `This` can be satisfied by an instance
// method of the same name, called on that first argument. When the interface gives the
// static requirement a default body, a conforming type that does not declare the static
// method gets the default body instead, even if it has an instance method of that name.

//TEST(compute):COMPARE_COMPUTE_EX(filecheck-buffer=CHECK):-cpu -compute -shaderobj -output-using-type
//TEST(compute):COMPARE_COMPUTE_EX(filecheck-buffer=CHECK):-vk -compute -shaderobj -output-using-type

interface IScale
{
    static float scale(This v, float k);
}

interface IHit
{
    float value() { return 0.0; }

    static float value(This h) { return h.value() + 100.0; }
}

struct Hit : IHit, IScale
{
    float x;

    override float value() { return x; }

    // Satisfies the static `IScale.scale`, which has no default body.
    float scale(float k) { return x * k; }
}

// A conforming type that declares the static overload itself.
struct ExplicitHit : IHit
{
    float x;

    override float value() { return x; }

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
    ExplicitHit explicitHit = { 5.0 };

    // CHECK: 103.0
    resultBuffer[0] = staticValue<Hit>(hit);
    // CHECK-NEXT: 3.0
    resultBuffer[1] = hit.value();
    // CHECK-NEXT: 6.0
    resultBuffer[2] = staticScale<Hit>(hit, 2.0);
    // CHECK-NEXT: -5.0
    resultBuffer[3] = staticValue<ExplicitHit>(explicitHit);
}
