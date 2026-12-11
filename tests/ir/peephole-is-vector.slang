// `__isVector<T>()` asks whether `T` itself is a vector type, not whether its
// element type is. The peephole pass folds it to a constant once `T` is
// concrete, either directly at the call site or after a generic function that
// calls it is specialized.

//TEST:COMPARE_COMPUTE(filecheck-buffer=CHECK):-cpu -output-using-type

//TEST_INPUT:ubuffer(data=[0 0 0 0 0 0 0 0 0 0 0 0 0 0], stride=4):out,name=outputBuffer
RWStructuredBuffer<int> outputBuffer;

struct S
{
    float3 v;
}

int isVectorInGeneric<T>()
{
    return __isVector<T>() ? 1 : 0;
}

int isVectorOfGenericElement<T>()
{
    return __isVector<vector<T, 3>>() ? 1 : 0;
}

int isVectorOfGenericCount<let N : int>()
{
    return __isVector<vector<float, N>>() ? 1 : 0;
}

int isMatrixOfGenericSize<let N : int>()
{
    return __isVector<matrix<float, N, N>>() ? 1 : 0;
}

[numthreads(1, 1, 1)]
void computeMain()
{
    outputBuffer[0] = __isVector<float3>() ? 1 : 0;
    outputBuffer[1] = __isVector<int2>() ? 1 : 0;
    outputBuffer[2] = __isVector<bool4>() ? 1 : 0;
    outputBuffer[3] = __isVector<vector<float, 1>>() ? 1 : 0;
    outputBuffer[4] = __isVector<vector<float2, 3>>() ? 1 : 0;
    outputBuffer[5] = __isVector<float>() ? 1 : 0;
    outputBuffer[6] = __isVector<float3x3>() ? 1 : 0;
    outputBuffer[7] = __isVector<S>() ? 1 : 0;
    outputBuffer[8] = __isVector<float[3]>() ? 1 : 0;
    outputBuffer[9] = isVectorInGeneric<float4>();
    outputBuffer[10] = isVectorInGeneric<int>();
    outputBuffer[11] = isVectorOfGenericElement<int>();
    outputBuffer[12] = isVectorOfGenericCount<2>();
    outputBuffer[13] = isMatrixOfGenericSize<2>();
}

// CHECK: type: int32_t
// CHECK-NEXT: 1
// CHECK-NEXT: 1
// CHECK-NEXT: 1
// CHECK-NEXT: 1
// CHECK-NEXT: 1
// CHECK-NEXT: 0
// CHECK-NEXT: 0
// CHECK-NEXT: 0
// CHECK-NEXT: 0
// CHECK-NEXT: 1
// CHECK-NEXT: 0
// CHECK-NEXT: 1
// CHECK-NEXT: 1
// CHECK-NEXT: 0
