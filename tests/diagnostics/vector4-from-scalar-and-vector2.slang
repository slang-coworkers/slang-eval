//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK): -target cpp -stage compute -entry computeMain -std legacy
//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK): -target cpp -stage compute -entry computeMain -std 2025

// A four-component vector built from one scalar and one two-component vector
// is given only three components. Before Slang 2026 the scalar is splatted to a
// two-component vector, so it appears twice in the result, and each such
// construction is reported as a use of a deprecated constructor. The check
// covers initializer lists, constructor calls, a generic element type, and an
// initializer list passed as a function argument, and `#pragma warning` can
// disable the warning. The Slang 2026 behavior is checked by
// `vector4-from-scalar-and-vector2-2026.slang`.

RWStructuredBuffer<int4> output;

int4 identity(int4 v)
{
    return v;
}

vector<T, 4> leadingScalar<T>(T x, vector<T, 2> yz)
{
    return vector<T, 4>(x, yz);
//CHECK:   ^^^^^^ use of deprecated declaration
//CHECK:   ^^^^^^ duplicates the scalar
}

[numthreads(1, 1, 1)]
void computeMain()
{
    int4 a = { 1, int2(2, 3) };
//CHECK:     ^ use of deprecated declaration
//CHECK:     ^ duplicates the scalar

    int4 b = { int2(1, 2), 3 };
//CHECK:     ^ use of deprecated declaration
//CHECK:     ^ duplicates the scalar

    int4 c = int4(1, int2(2, 3));
//CHECK:     ^^^^ use of deprecated declaration
//CHECK:     ^^^^ duplicates the scalar

    int4 d = int4(int2(1, 2), 3);
//CHECK:     ^^^^ use of deprecated declaration
//CHECK:     ^^^^ duplicates the scalar

    int4 e = identity({ int2(1, 2), 3 });
//CHECK:              ^ use of deprecated declaration
//CHECK:              ^ duplicates the scalar

#pragma warning(push)
#pragma warning(disable: 31200)
    int4 f = { 1, int2(2, 3) };
    int4 g = int4(int2(1, 2), 3);
#pragma warning(pop)

    output[0] = a + b + c + d + e + f + g + leadingScalar(1, int2(2, 3));
}
