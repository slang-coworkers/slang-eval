//TEST:SIMPLE(filecheck=WGSL): -target wgsl -entry computeMain -stage compute
//TEST:SIMPLE(filecheck=SPV): -target wgsl-spirv-asm -entry computeMain -stage compute
//TEST(compute):COMPARE_COMPUTE_EX(filecheck-buffer=BUF):-wgpu -compute -output-using-type
//TEST(compute):COMPARE_COMPUTE_EX(filecheck-buffer=BUF):-cpu -compute -output-using-type

// Comparisons passed as arguments of a vector constructor, a struct constructor and an ordinary
// call, with a `<` argument followed by a `>` or `>=` argument. Without parentheses around each
// comparison, WGSL parses `f(a < b, a > b)` as the templated identifier `a<b, a>`. The functions
// are `[noinline]` and compare their parameters, so the operand before each `<` is emitted as a
// plain identifier.

//TEST_INPUT:ubuffer(data=[1.0 2.0], stride=4):name=inputs
RWStructuredBuffer<float> inputs;

//TEST_INPUT:ubuffer(data=[0 0 0 0 0 0], stride=4):out,name=outputs
RWStructuredBuffer<int> outputs;

[noinline]
bool2 lessAndGreater(float a, float b)
{
    // WGSL-LABEL: fn lessAndGreater
    // WGSL: vec2<bool>((a{{[_0-9]*}} < b{{[_0-9]*}}), (a{{[_0-9]*}} > b{{[_0-9]*}}))
    return bool2(a < b, a > b);
}

[noinline]
bool3 lessLeqGeq(float a, float b)
{
    // WGSL-LABEL: fn lessLeqGeq
    // WGSL: vec3<bool>((a{{[_0-9]*}} < b{{[_0-9]*}}), (a{{[_0-9]*}} <= b{{[_0-9]*}}), (a{{[_0-9]*}} >= b{{[_0-9]*}}))
    return bool3(a < b, a <= b, a >= b);
}

struct Order
{
    bool isLess;
    bool isGreater;
};

[noinline]
Order makeOrder(float a, float b)
{
    // WGSL-LABEL: fn makeOrder
    // WGSL: ((a{{[_0-9]*}} < b{{[_0-9]*}}), (a{{[_0-9]*}} > b{{[_0-9]*}}))
    return Order(a < b, a > b);
}

[noinline]
int encode(bool x, bool y)
{
    return (x ? 2 : 0) + (y ? 1 : 0);
}

[noinline]
int callWithComparisons(float a, float b)
{
    // WGSL-LABEL: fn callWithComparisons
    // WGSL: encode{{[_0-9]*}}((a{{[_0-9]*}} < b{{[_0-9]*}}), (a{{[_0-9]*}} > b{{[_0-9]*}}))
    return encode(a < b, a > b);
}

// SPV: OpEntryPoint

[shader("compute")]
[numthreads(1, 1, 1)]
void computeMain()
{
    float a = inputs[0];
    float b = inputs[1];

    bool2 lg = lessAndGreater(a, b);
    outputs[0] = (lg.x ? 2 : 0) + (lg.y ? 1 : 0);

    bool3 llg = lessLeqGeq(a, b);
    outputs[1] = (llg.x ? 4 : 0) + (llg.y ? 2 : 0) + (llg.z ? 1 : 0);

    Order order = makeOrder(b, a);
    outputs[2] = (order.isLess ? 2 : 0) + (order.isGreater ? 1 : 0);

    outputs[3] = callWithComparisons(a, b);
    outputs[4] = callWithComparisons(b, a);
    outputs[5] = callWithComparisons(a, a);
}

// BUF: type: int32_t
// BUF-NEXT: 2
// BUF-NEXT: 6
// BUF-NEXT: 1
// BUF-NEXT: 2
// BUF-NEXT: 1
// BUF-NEXT: 0
