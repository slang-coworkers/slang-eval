//TEST:SIMPLE(filecheck=WGSL): -target wgsl -entry computeMain -stage compute
//TEST(compute):COMPARE_COMPUTE(filecheck-buffer=BUF):-cpu -output-using-type

// WGSL template-list discovery (https://www.w3.org/TR/WGSL/#template-lists-sec) reads an
// identifier followed by `<` as the start of a template list, and a `>` or `>=` at the same
// parenthesis depth closes it -- even across a `,`. An argument list such as
// `vec2<bool>(a_0 < b_0, a_0 > b_0)` therefore parses as the templated identifier
// `a_0<b_0, a_0>` followed by a stray `b_0`, and the module is rejected downstream. The WGSL
// emitter wraps every relational comparison in parentheses, so a comparison can never open a
// template-list candidate at argument-list depth: a `)` discards candidates opened inside it.
// Constructor arguments and `[noinline]` function-call arguments are both covered -- the
// operand before `<` is a parameter name there, emitted as a plain identifier that can start
// a template list. All four relational operators appear in argument position.

//TEST_INPUT:ubuffer(data=[1.0 2.0 1.0], stride=4):name=floatInput
RWStructuredBuffer<float> floatInput;

//TEST_INPUT:ubuffer(data=[2], stride=4):name=intInput
RWStructuredBuffer<int> intInput;

//TEST_INPUT:ubuffer(data=[0 0 0 0 0 0 0], stride=4):out,name=outputBuffer
RWStructuredBuffer<int> outputBuffer;

[noinline]
int b2i(bool b)
{
    return b ? 1 : 0;
}

[noinline]
int pick(bool x, bool y)
{
    return (x ? 2 : 0) + (y ? 1 : 0);
}

[noinline]
bool2 compareVec2(float a, float b)
{
    //WGSL-DAG: vec2<bool>((a{{[_0-9]+}} < b{{[_0-9]+}}), (a{{[_0-9]+}} > b{{[_0-9]+}}))
    return bool2(a < b, a > b);
}

[noinline]
bool3 compareVec3(float a, float b, float c)
{
    //WGSL-DAG: vec3<bool>((a{{[_0-9]+}} <= b{{[_0-9]+}}), (c{{[_0-9]+}} > b{{[_0-9]+}}), (a{{[_0-9]+}} >= c{{[_0-9]+}}))
    return bool3(a <= b, c > b, a >= c);
}

[noinline]
int fromCall(float a, float b)
{
    //WGSL-DAG: pick{{[_0-9]+}}((a{{[_0-9]+}} < b{{[_0-9]+}}), (a{{[_0-9]+}} >= b{{[_0-9]+}}))
    return pick(a < b, a >= b);
}

[noinline]
int fromLiteral(int i)
{
    //WGSL-DAG: pick{{[_0-9]+}}((i{{[_0-9]+}} < i32(2)), (i{{[_0-9]+}} > i32(2)))
    return pick(i < 2, i > 2);
}

[shader("compute")]
[numthreads(1, 1, 1)]
void computeMain()
{
    float a = floatInput[0];
    float b = floatInput[1];
    float c = floatInput[2];
    int i = intInput[0];

    outputBuffer[0] = b2i(compareVec2(a, b).x);
    outputBuffer[1] = b2i(compareVec2(a, b).y);
    outputBuffer[2] = fromCall(a, b);
    outputBuffer[3] = fromLiteral(i);
    outputBuffer[4] = b2i(compareVec3(a, b, c).x);
    outputBuffer[5] = b2i(compareVec3(a, b, c).y);
    outputBuffer[6] = b2i(compareVec3(a, b, c).z);
}

//BUF: 1
//BUF-NEXT: 0
//BUF-NEXT: 2
//BUF-NEXT: 0
//BUF-NEXT: 1
//BUF-NEXT: 0
//BUF-NEXT: 1
