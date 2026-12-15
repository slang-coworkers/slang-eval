//TEST:INTERPRET(filecheck=CHECK):

// Reverse-mode companion to autodiff-user-ifloat-neg.slang: the same user-defined `IFloat` +
// `IDifferentiable` unary `-` path under `bwd_diff`. Keep the `(int)` casts of the printed
// adjoint: this family of tests guards the byte-code interpreter's float→signed-int cast of a
// negative value, so printing with `%f` would silently drop the coverage.

// Most of the `IFloat` surface below exists only to satisfy conformance; the tested expression
// exercises `mul` (via `x*x`), `neg` (via unary `-`), and `__init`.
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
    var dp = diffPair(MyFloat(3.0), MyFloat(0.0));
    bwd_diff(squareNeg)(dp, MyFloat(1.0));
    //CHECK: 3 -6
    printf("%d %d\n", (int)dp.p.v, (int)dp.d.v);
}
