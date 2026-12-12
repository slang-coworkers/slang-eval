// A pair of comparisons on a member access, e.g. `uv.y < a || uv.y > (a)`,
// was parsed as a generic application `uv.y<a || uv.y>(a)`, so compilation
// failed with E39999 "expected a generic when using '<...>'". A swizzle is a
// plain value and can never take generic arguments, so `<` and `>` must parse
// as comparison operators here, exactly as they already do for a plain local
// or a struct field. The positive controls at the end pin the opposite side:
// `<...>` after a member that really is a generic must keep parsing as a
// generic application. (shader-slang/slang#13426)

//TEST:COMPARE_COMPUTE(filecheck-buffer=CHECK):-cpu -output-using-type

//TEST_INPUT: set outputBuffer = out ubuffer(data=[0 0 0 0 0 0 0 0 0 0 0 0 0 0 0], stride=4)
RWStructuredBuffer<int> outputBuffer;

struct Fields
{
    float2 v;
    float y;
};

struct Host
{
    int get<let N : int>()
    {
        return N;
    }
    static int sget<T>()
    {
        return 7;
    }
};

interface IThing
{
    int get<let N : int>();
}

struct Thing : IThing
{
    int get<let N : int>()
    {
        return N;
    }
}

struct IfaceHost
{
    IThing o;
};

float2 makeVec()
{
    return float2(0.75, 0.25);
}

bool applyBand(IFunc<bool, float2> f, float2 u)
{
    return f(u);
}

int pickHalf<T>(T seed, float2 v, float lim)
{
    // A swizzle inside a generic body. The comparison operands stay
    // concrete so the `<` and `>` operators are defined.
    if (v.y < lim || v.y > (lim))
        return 1;
    return 0;
}

[numthreads(1, 1, 1)]
void computeMain()
{
    float2 uv = float2(0.25, 0.75);
    float a = 0.5;
    float y = 0.75;
    float ay = 0.5;
    Fields s;
    s.v = float2(0.9, 0.1);
    s.y = 0.9;
    float2 arr[2];
    arr[0] = float2(0.6, 0.4);
    float2x2 m = float2x2(0.5, 0.2, 0.3, 0.4);
    float2* p = &uv;

    // Plain local: parsed as comparisons before the fix; must keep working.
    if (y < a || y > (a))
        outputBuffer[0] = 1;
    else
        outputBuffer[0] = 0;
    // CHECK: 1

    // Struct field: parsed as comparisons before the fix; must keep working.
    if (s.y < a || s.y > (a))
        outputBuffer[1] = 1;
    else
        outputBuffer[1] = 0;
    // CHECK: 1

    // Vector swizzle: the issue's repro, previously misparsed as
    // `uv.y<a || uv.y>(a)`.
    if (uv.y < a || uv.y > (a))
        outputBuffer[2] = 1;
    else
        outputBuffer[2] = 0;
    // CHECK: 1

    // The ShaderToy shape from the report: both `&&` and `||`, an `>` with a
    // parenthesized operand, and `+` on the right of a later `<`. `uv.y` is
    // outside both bands ([ay, ay+0.006] and [1-ay, 1-ay+0.006]).
    if (uv.y > ay && uv.y < ay + 0.006 || uv.y > (1.0 - ay) && uv.y < 1.0 - ay + 0.006)
        outputBuffer[3] = 1;
    else
        outputBuffer[3] = 0;
    // CHECK: 0

    // Nested swizzle: 0.1 < 0.5 is true.
    if (s.v.y < a || s.v.y > (a))
        outputBuffer[4] = 1;
    else
        outputBuffer[4] = 0;
    // CHECK: 1

    // Swizzle of a call result.
    if (makeVec().y < a || makeVec().y > (a))
        outputBuffer[5] = 1;
    else
        outputBuffer[5] = 0;
    // CHECK: 1

    // Swizzle of an array element.
    if (arr[0].y < a || arr[0].y > (a))
        outputBuffer[6] = 1;
    else
        outputBuffer[6] = 0;
    // CHECK: 1

    // Matrix swizzle: 0.5 < 0.5 and 0.5 > 0.5 are both false.
    if (m._m00 < a || m._m00 > (a))
        outputBuffer[7] = 1;
    else
        outputBuffer[7] = 0;
    // CHECK: 0

    // Tuple element.
    if (makeTuple(0.25, 0.75)._0 < a || makeTuple(0.25, 0.75)._0 > (a))
        outputBuffer[8] = 1;
    else
        outputBuffer[8] = 0;
    // CHECK: 1

    // Member access through a pointer: previously reported a spurious E30101
    // about dereferencing `vector<float,2>` (0.75 > 0.5 makes the row true).
    if (p->y < a || p->y > (a))
        outputBuffer[9] = 1;
    else
        outputBuffer[9] = 0;
    // CHECK: 1

    // Swizzle inside a generic body (element type is the parameter `T`).
    outputBuffer[10] = pickHalf(0.5, uv, a);
    // CHECK: 1

    // Swizzle inside a lambda body.
    if (applyBand((float2 u) => u.y < a || u.y > (a), uv))
        outputBuffer[11] = 1;
    else
        outputBuffer[11] = 0;
    // CHECK: 1

    // Positive controls: `<...>` after a member that really is a generic must
    // still parse as a generic application.
    Host h;
    outputBuffer[12] = h.get<3>();
    // CHECK: 3

    outputBuffer[13] = Host::sget<int>();
    // CHECK: 7

    // Through an interface-typed member, checked via an existential open.
    IfaceHost ih;
    ih.o = Thing();
    outputBuffer[14] = ih.o.get<4>();
    // CHECK: 4
}
