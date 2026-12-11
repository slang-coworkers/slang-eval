// A function-local struct takes bracketed attributes in its modifier list.

//TEST:COMPARE_COMPUTE(filecheck-buffer=CHECK):-cpu -output-using-type

[__AttributeUsage(_AttributeTargets.Struct)]
struct TagAttribute
{
    int value;
};

int test(int r)
{
    [Tag(1)] struct Val
    {
        int a;
        int b;
    };

    Val v;
    v.a = r + 1;
    v.b = 2;
    return v.a + v.b;
}

//TEST_INPUT:ubuffer(data=[0 0 0 0], stride=4):out,name=outputBuffer
RWStructuredBuffer<int> outputBuffer;

[numthreads(1, 1, 1)]
void computeMain(int3 dispatchThreadID: SV_DispatchThreadID)
{
    // CHECK: 3
    outputBuffer[0] = test(dispatchThreadID.x);
}
