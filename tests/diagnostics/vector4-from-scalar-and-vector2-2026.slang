//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK): -target cpp -stage compute -entry computeMain -std 2026

// From Slang 2026 on, the constructors that build a four-component vector from
// one scalar and one two-component vector are removed, so each use that
// `vector4-from-scalar-and-vector2.slang` reports as deprecated for earlier
// language versions is an error here.

RWStructuredBuffer<int4> output;

int4 identity(int4 v)
{
    return v;
}

vector<T, 4> leadingScalar<T>(T x, vector<T, 2> yz)
{
    return vector<T, 4>(x, yz);
//CHECK:   ^^^^^^ use of removed declaration
//CHECK:   ^^^^^^ needs four components
}

[numthreads(1, 1, 1)]
void computeMain()
{
    int4 a = { 1, int2(2, 3) };
//CHECK:     ^ use of removed declaration
//CHECK:     ^ needs four components

    int4 b = { int2(1, 2), 3 };
//CHECK:     ^ use of removed declaration
//CHECK:     ^ needs four components

    int4 c = int4(1, int2(2, 3));
//CHECK:     ^^^^ use of removed declaration
//CHECK:     ^^^^ needs four components

    int4 d = int4(int2(1, 2), 3);
//CHECK:     ^^^^ use of removed declaration
//CHECK:     ^^^^ needs four components

    int4 e = identity({ int2(1, 2), 3 });
//CHECK:              ^ use of removed declaration
//CHECK:              ^ needs four components

    output[0] = a + b + c + d + e + leadingScalar(1, int2(2, 3));
}
