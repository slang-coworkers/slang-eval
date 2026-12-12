// `__isVector<T>()` classifies `T` itself: true for a builtin vector type,
// including a nested one like `vector<float2, 3>`, false for the scalar or
// matrix that the other `__is*` type queries classify element-wise. The
// peephole fold used to unwrap the operand to its element type before the
// vector test, so only a nested vector ever folded true.

//TEST:COMPARE_COMPUTE(filecheck-buffer=CHECK):-cpu -output-using-type

//TEST_INPUT: set outputBuffer = out ubuffer(data=[0 0 0 0 0 0], stride=4)
RWStructuredBuffer<int> outputBuffer;

int probe<T>()
{
    return __isVector<T>() ? 1 : 0;
}

[numthreads(1, 1, 1)]
void computeMain()
{
    outputBuffer[0] = __isVector<float3>() ? 1 : 0;
    // CHECK: 1

    outputBuffer[1] = __isVector<float>() ? 1 : 0;
    // CHECK: 0

    outputBuffer[2] = __isVector<float3x3>() ? 1 : 0;
    // CHECK: 0

    outputBuffer[3] = __isVector<vector<float2, 3>>() ? 1 : 0;
    // CHECK: 1

    // The fold waits for the element type to become concrete, so a generic
    // parameter only folds once the call is specialized.
    outputBuffer[4] = probe<float3>();
    // CHECK: 1

    outputBuffer[5] = probe<float>();
    // CHECK: 0
}
