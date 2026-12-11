// Coverage counting modes instrument every function with atomic counter increments,
// including the functions that forward and backward differentiation transform. The
// counters are non-differentiable side effects, so a shader that differentiates a
// function compiles with each counting mode enabled.

//TEST:SIMPLE(filecheck=CHECK):-target cpp -stage compute -entry computeMain -trace-coverage
//TEST:SIMPLE(filecheck=CHECK):-target cpp -stage compute -entry computeMain -trace-function-coverage
//TEST:SIMPLE(filecheck=CHECK):-target cpp -stage compute -entry computeMain -trace-branch-coverage
//TEST:SIMPLE(filecheck=CHECK):-target cpp -stage compute -entry computeMain -trace-coverage -trace-function-coverage -trace-branch-coverage
//TEST:SIMPLE(filecheck=SPIRV):-target spirv -stage compute -entry computeMain -trace-coverage -trace-function-coverage -trace-branch-coverage

RWStructuredBuffer<float> floatBuffer;

[Differentiable]
float f(float x)
{
    float result = x * x;
    if (x > 0.0)
        result = result * x;
    for (int i = 0; i < 2; i++)
        result = result + x;
    return result;
}

[shader("compute")]
[numthreads(1, 1, 1)]
void computeMain()
{
    floatBuffer[1] = fwd_diff(f)(diffPair(floatBuffer[0], 1.0)).d;

    var dp = diffPair(floatBuffer[0]);
    bwd_diff(f)(dp, 1.0);
    floatBuffer[2] = dp.d;
}

// The forward derivative of `f` carries the counter increments that instrument `f`.
//CHECK-LABEL: s_fwd_f_0(DiffPair_float_0
//CHECK: _slang_atomic_add_u64{{.*}}_slang_coverage
//CHECK-LABEL: void _computeMain(

//SPIRV: OpEntryPoint
//SPIRV: __slang_coverage
//SPIRV: OpAtomicIAdd
