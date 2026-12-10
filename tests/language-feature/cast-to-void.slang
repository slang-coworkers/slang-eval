// An explicit `(void)expr` cast discards the value of `expr` but still evaluates `expr` for
// its side effects. The cast itself computes nothing, so the shader compiles for every
// target, including direct SPIR-V emission, and the side effects of `expr` are kept.

//TEST:SIMPLE(filecheck=SPIRV):-target spirv-asm -entry computeMain -stage compute
//TEST:SIMPLE(filecheck=HLSL):-target hlsl -entry computeMain -stage compute
//TEST:SIMPLE(filecheck=GLSL):-target glsl -entry computeMain -stage compute
//TEST:COMPARE_COMPUTE(filecheck-buffer=BUF):-cpu -output-using-type
//TEST:COMPARE_COMPUTE(filecheck-buffer=BUF):-vk -output-using-type

// SPIRV: OpEntryPoint GLCompute
// HLSL: computeMain
// GLSL: main

enum Color : int
{
    Red = 1,
    Green = 2,
    Blue = 3
}

//TEST_INPUT:ubuffer(data=[0 0 0 0], stride=4):out,name=outputBuffer
RWStructuredBuffer<int> outputBuffer;

[NoDiscard]
int bump(int amount)
{
    outputBuffer[1] += amount;
    return outputBuffer[1];
}

[shader("compute")]
[numthreads(1, 1, 1)]
void computeMain(uint3 tid: SV_DispatchThreadID)
{
    Color c = Color.Green;
    int x = int(c);

    (void)x;
    (void)c;
    (void)(x + 1.0f);

    // Discarding the result of a call still runs the call: `outputBuffer[1]` ends at 5.
    (void)bump(2);
    (void)bump(3);

    // A discarded expression with a side effect of its own still has that side effect.
    int y = 7;
    (void)(y += x);

    outputBuffer[0] = x;
    outputBuffer[2] = y;
    outputBuffer[3] = 1;
}

// BUF: type: int32_t
// BUF-NEXT: 2
// BUF-NEXT: 5
// BUF-NEXT: 9
// BUF-NEXT: 1
