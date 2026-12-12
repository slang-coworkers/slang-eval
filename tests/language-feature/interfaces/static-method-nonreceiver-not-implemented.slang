//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK): -target spirv

// A static interface requirement whose first parameter is not a receiver type
// (here `Packed`) cannot be satisfied by an instance method of the conforming
// type: witness synthesis must not adapt the instance method by treating that
// parameter as its implicit `this` argument. With no default implementation to
// fall back to, the conformance is a hard error rather than a silently mis-bound
// witness that would lower to a call passing `Packed` data where the instance
// method expects its own receiver (the crash reported for #13260).

struct Packed
{
    uint instance;
    float2 uv;
}

interface IVal
{
    float value() { return 0.0; }
    static float value(Packed p);
//CHECK:         ^^^^^ see interface requirement declaration of 'value'
}

struct Impl : IVal
{
    // The same-name instance method legitimately overrides the *instance*
    // requirement above, but it can never satisfy the static one.
    override float value() { return 1.0; }
//CHECK:           ^^^^^ interface requirement mismatch
//CHECK:           ^^^^^ member 'value' does not match interface requirement.
}

float callValue<Foo : IVal>(Packed p)
{
    return Foo::value(p);
}

RWStructuredBuffer<float> result;

[numthreads(1, 1, 1)]
void computeMain()
{
    Packed p;
    p.instance = 3;
    p.uv = float2(1.5, 2.5);
    result[0] = callValue<Impl>(p);
}
