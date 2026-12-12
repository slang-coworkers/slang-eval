// A static interface requirement whose first parameter is `This` can be satisfied
// by an *instance* method of the conforming type: witness synthesis builds a static
// wrapper that invokes the instance method on the first argument, treating it as
// the receiver.
//
//     interface IInc { static int inc(This val, int x); }
//     struct Inc : IInc { int inc(int x) { ... } }
//
// Synthesized:
//     static int $__syn_inc(Inc val, int x) { return val.inc(x); }
//
// The receiver-check guard that prevents the mis-binding reported for #13260 must
// keep accepting this adaptation, since the substituted `This` parameter is
// exactly the instance method's receiver type. The instance method below reads
// its receiver, so a mis-bound receiver would show up as a wrong value.

//TEST(compute):COMPARE_COMPUTE(filecheck-buffer=CHECK):-cpu -shaderobj -output-using-type

interface IInc
{
    static int inc(This val, int x);
}

struct Inc : IInc
{
    int base;
    int inc(int x) { return base + x; }
}

//TEST_INPUT: type_conformance Inc:IInc = 0

//TEST_INPUT:ubuffer(data=[0 0 0 0], stride=4):out,name=outputBuffer
RWStructuredBuffer<int> outputBuffer;

[numthreads(1, 1, 1)]
void computeMain()
{
    Inc v;
    v.base = 5;

    // Static requirement invoked through the conforming type.
    outputBuffer[0] = Inc::inc(v, 10);
    // CHECK: 15

    // Through a generic constrained by the interface.
    outputBuffer[1] = callInc(v, 10);
    // CHECK: 15

    // Through a dynamic object whose conformance is known statically.
    IInc dyn = createDynamicObject<IInc, Inc>(0, Inc(10));
    outputBuffer[2] = dyn.inc(dyn, 10);
    // CHECK: 20
}

int callInc<T : IInc>(T val, int x)
{
    return T.inc(val, x);
}
