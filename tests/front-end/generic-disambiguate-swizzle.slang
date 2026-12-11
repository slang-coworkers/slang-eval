//TEST:COMPARE_COMPUTE(filecheck-buffer=CHECK): -cpu -output-using-type
//TEST:COMPARE_COMPUTE(filecheck-buffer=CHECK): -vk -output-using-type

// A `<` after a swizzle is a less-than operator, even when a later `>` is
// directly followed by `(`. Consider `uv.y < a || uv.y > (a)`: the tokens
// after `uv.y` also spell a generic application `uv.y<a || uv.y>(a)`, but a
// swizzle selects components of a value and can never name a generic. The same
// holds for a property read through an interface-typed value that checking
// first copies into a temporary.

struct Holder
{
    float2 v;
    float s;

    int add<let N : int>(int x) { return x + N; }
}

float outsideVector(float2 uv, float a)
{
    return (uv.y < a || uv.y > (a)) ? 1.0 : 0.0;
}

// The band test a ShaderToy shader writes in GLSL, where `(1.0 - ay)` is
// ordinary grouping.
float inBand(float2 uv, float ay)
{
    if (uv.y > ay && uv.y < ay + 0.006 || uv.y > (1.0 - ay) && uv.y < 1.0 - ay + 0.006)
        return 1.0;
    return 0.0;
}

float outsideScalar(float f, float a)
{
    return (f.x < a || f.x > (a)) ? 1.0 : 0.0;
}

float outsideMatrix(float2x2 m, float a)
{
    return (m._m01 < a || m._m01 > (a)) ? 1.0 : 0.0;
}

float outsideTuple(Tuple<float, int> t, float a)
{
    return (t._0 < a || t._0 > (a)) ? 1.0 : 0.0;
}

float outsideMember(Holder h, float a)
{
    return (h.v.y < a || h.v.y > (a)) ? 1.0 : 0.0;
}

float outsideIntVector(int2 iv, int n)
{
    return (iv.x < n || iv.x > (n)) ? 1.0 : 0.0;
}

interface IShape
{
    property float2 center { get; }
    property float radius { get; }
    int add<let N : int>(int x);
}

struct Circle : IShape
{
    float2 c;
    float r;
    property float2 center { get { return c; } }
    property float radius { get { return r; } }
    int add<let N : int>(int x) { return x + N; }
}

IShape makeShape(float2 c, float r)
{
    Circle circle;
    circle.c = c;
    circle.r = r;
    return circle;
}

float outsideInterfaceSwizzle(float2 uv, float a)
{
    return (makeShape(uv, a).center.y < a || makeShape(uv, a).center.y > (a)) ? 1.0 : 0.0;
}

float outsideInterfaceProperty(float2 uv, float a)
{
    return (makeShape(uv, uv.y).radius < a || makeShape(uv, uv.y).radius > (a)) ? 1.0 : 0.0;
}

//TEST_INPUT: set outputBuffer = out ubuffer(data=[0.25 0.5 0.75 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0], stride=4)
RWStructuredBuffer<float> outputBuffer;

[numthreads(1, 1, 1)]
void computeMain()
{
    float2 uv = float2(outputBuffer[0], outputBuffer[1]);
    float a = outputBuffer[2];

    Holder h;
    h.v = uv;
    h.s = a;

    // CHECK: 0.25
    // CHECK-NEXT: 0.5
    // CHECK-NEXT: 0.75

    // CHECK-NEXT: 1.0
    outputBuffer[3] = outsideVector(uv, a);
    // CHECK-NEXT: 0.0
    outputBuffer[4] = outsideVector(uv, uv.y);
    // CHECK-NEXT: 1.0
    outputBuffer[5] = outsideVector(uv, uv.x);

    // CHECK-NEXT: 1.0
    outputBuffer[6] = inBand(uv, uv.y - 0.001);
    // CHECK-NEXT: 0.0
    outputBuffer[7] = inBand(uv, a);

    // CHECK-NEXT: 1.0
    outputBuffer[8] = outsideScalar(uv.x, a);
    // CHECK-NEXT: 0.0
    outputBuffer[9] = outsideScalar(a, a);

    // CHECK-NEXT: 1.0
    outputBuffer[10] = outsideMatrix(float2x2(0.0, uv.x, 0.0, 0.0), a);

    // CHECK-NEXT: 1.0
    outputBuffer[11] = outsideTuple(makeTuple(uv.y, 1), a);

    // CHECK-NEXT: 0.0
    outputBuffer[12] = outsideMember(h, uv.y);

    // CHECK-NEXT: 1.0
    outputBuffer[13] = outsideIntVector(int2(1, 2), 2);
    // CHECK-NEXT: 0.0
    outputBuffer[14] = outsideIntVector(int2(2, 2), 2);

    // CHECK-NEXT: 1.0
    outputBuffer[15] = outsideInterfaceSwizzle(uv, a);
    // CHECK-NEXT: 0.0
    outputBuffer[16] = outsideInterfaceProperty(uv, uv.y);
    // CHECK-NEXT: 1.0
    outputBuffer[17] = outsideInterfaceProperty(uv, uv.x);

    // A generic method on a member access still parses as a generic application.
    // CHECK-NEXT: 5.0
    outputBuffer[18] = float(h.add<2>(3));
    // CHECK-NEXT: 7.0
    outputBuffer[19] = float(makeShape(uv, a).add<4>(3));
}
