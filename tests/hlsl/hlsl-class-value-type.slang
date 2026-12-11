//TEST:COMPARE_COMPUTE(filecheck-buffer=CHECK): -cpu -source-language hlsl -output-using-type
//TEST:COMPARE_COMPUTE(filecheck-buffer=CHECK): -vk -source-language hlsl -output-using-type

// An HLSL `class` declares a value type, just like an HLSL `struct`: brace initialization
// constructs it, assignment and parameter passing copy it, and it can be a buffer element.

class Value
{
    int x;
    int y;

    int sum() { return x + y; }
};

//TEST_INPUT:ubuffer(data=[3 4], stride=8):name=inputBuffer
StructuredBuffer<Value> inputBuffer;

//TEST_INPUT:ubuffer(data=[0 0], stride=8):name=valueBuffer
RWStructuredBuffer<Value> valueBuffer;

//TEST_INPUT:ubuffer(data=[0 0 0 0 0 0 0 0], stride=4):out,name=outputBuffer
RWStructuredBuffer<int> outputBuffer;

// The parameter is a copy, so changing it leaves the caller's value unchanged.
Value addTen(Value v)
{
    v.x += 10;
    return v;
}

[numthreads(1, 1, 1)]
void computeMain()
{
    Value original = { 1, 2 };
    Value copy = original;
    copy.x = 5;
    // CHECK: 1
    outputBuffer[0] = original.x;
    // CHECK-NEXT: 5
    outputBuffer[1] = copy.x;

    Value returned = addTen(original);
    // CHECK-NEXT: 1
    outputBuffer[2] = original.x;
    // CHECK-NEXT: 11
    outputBuffer[3] = returned.x;

    // CHECK-NEXT: 7
    outputBuffer[4] = inputBuffer[0].sum();

    valueBuffer[0] = returned;
    returned.y = 20;
    // CHECK-NEXT: 11
    outputBuffer[5] = valueBuffer[0].x;
    // CHECK-NEXT: 2
    outputBuffer[6] = valueBuffer[0].y;

    class Local
    {
        int z;
    };
    Local local = { 8 };
    // CHECK-NEXT: 8
    outputBuffer[7] = local.z;
}
