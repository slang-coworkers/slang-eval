//TEST:INTERPRET(filecheck=CHECK):

// Forward and backward differentiation of unary `-` applied to a user-defined `IFloat` type.
// Unary `-` resolves to the generic `IFloat` operator, which calls the type's `neg()` method.
// The results are negative, so printing them both as `float` and as `int` also checks that the
// interpreter converts a negative `float` to `int` correctly.

struct MyFloat : IFloat, IDifferentiable
{
    float v;
    [Differentiable] __init(float value) { v = value; }
    [Differentiable] __init(MyFloat other) { v = other.v; }
    [Differentiable] float toFloat() { return v; }
    [Differentiable] MyFloat add(MyFloat o) { return MyFloat(v + o.v); }
    [Differentiable] MyFloat sub(MyFloat o) { return MyFloat(v - o.v); }
    [Differentiable] MyFloat mul(MyFloat o) { return MyFloat(v * o.v); }
    [Differentiable] MyFloat div(MyFloat o) { return MyFloat(v / o.v); }
    [Differentiable] MyFloat mod(MyFloat o) { return MyFloat(v % o.v); }
    [Differentiable] MyFloat neg() { return MyFloat(-v); }
    [Differentiable] MyFloat scale<T : __BuiltinFloatingPointType>(T s) { return MyFloat(v * s.toFloat()); }
    bool equals(MyFloat o) { return v == o.v; }
    bool lessThan(MyFloat o) { return v < o.v; }
    bool lessThanOrEquals(MyFloat o) { return v <= o.v; }
}

[Differentiable]
MyFloat squareNeg(MyFloat x) { return -(x * x); }

void main()
{
    let fwdNeg = fwd_diff(squareNeg)(diffPair(MyFloat(3.0), MyFloat(1.0)));
    // CHECK: -9.0 -6.0
    printf("%.1f %.1f\n", fwdNeg.p.v, fwdNeg.d.v);
    // CHECK: -9 -6
    printf("%d %d\n", (int)fwdNeg.p.v, (int)fwdNeg.d.v);

    var x = diffPair(MyFloat(3.0), MyFloat(0.0));
    bwd_diff(squareNeg)(x, MyFloat(1.0));
    // CHECK: -6.0
    printf("%.1f\n", x.d.v);
    // CHECK: -6
    printf("%d\n", (int)x.d.v);
}
