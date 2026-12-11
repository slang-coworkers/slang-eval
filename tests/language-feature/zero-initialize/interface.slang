// `-zero-initialize` gives a variable declared without an initializer the zero-filled value of its
// type. The option applies to interface-typed variables without reporting the error that an
// explicit default initialization `IFoo foo = {};` gets.

//TEST:SIMPLE(filecheck=CHECK): -target hlsl -stage compute -entry computeMain -zero-initialize
//CHECK: standard error = {
//CHECK-NEXT: }
//CHECK: void computeMain

interface IFoo
{
    int get();
}

struct Impl : IFoo
{
    int v;
    int get() { return v; }
}

struct Aggregate
{
    int x;
    IFoo foo;
}

RWStructuredBuffer<int> outputBuffer;

[numthreads(1, 1, 1)]
void computeMain()
{
    IFoo foo;
    Aggregate agg;
    if (outputBuffer[0] == 0)
    {
        Impl impl;
        impl.v = 1;
        foo = impl;
        agg.foo = impl;
    }
    outputBuffer[0] = foo.get() + agg.foo.get() + agg.x;
}
