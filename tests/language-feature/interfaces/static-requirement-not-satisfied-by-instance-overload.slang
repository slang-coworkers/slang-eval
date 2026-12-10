//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK): -target spirv

// An instance method can satisfy a static requirement of the same name only when the
// requirement's first parameter can act as `this` for that method, as in
// `static float value(This h)`. Here the first parameter of the static `value(Packed)`
// is a `Packed`, so the instance `value()` of `Hit` does not satisfy it, and there is
// no default body to fall back to.

struct Packed
{
    uint instance;
}

interface IHit
{
    float value();
    static float value(Packed p);
//CHECK:         ^^^^^ see interface requirement declaration of 'value'
}

struct Hit : IHit
{
    uint instance;

    float value() { return float(instance); }
//CHECK:  ^^^^^ interface requirement mismatch
//CHECK:  ^^^^^ member 'value' does not match interface requirement.
}

float valueOfPacked<T : IHit>(Packed p)
{
    return T.value(p);
}

RWStructuredBuffer<float> result;

[numthreads(1, 1, 1)]
void computeMain()
{
    Packed p = { 3 };
    result[0] = valueOfPacked<Hit>(p);
}
