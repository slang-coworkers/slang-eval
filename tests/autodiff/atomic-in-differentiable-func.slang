// Atomic operations inside a differentiated function are non-differentiable side effects
// that stay in the primal computation. The derivative of the surrounding arithmetic is
// unchanged, a forward derivative runs each atomic once per call, and a backward
// derivative uses the value the primal computation's atomic returned.

//TEST(compute):COMPARE_COMPUTE(filecheck-buffer=CHECK):-cpu -output-using-type
//TEST(compute, vulkan):COMPARE_COMPUTE(filecheck-buffer=CHECK):-vk -output-using-type
//TEST(compute):COMPARE_COMPUTE(filecheck-buffer=CHECK):-cuda -output-using-type

//TEST_INPUT: set counters = ubuffer(data=[0 0 0 0], stride=4)
RWStructuredBuffer<Atomic<uint>> counters;

//TEST_INPUT: set outputBuffer = out ubuffer(data=[0 0 0 0 0 0 0 0 0 0 0 0], stride=4)
RWStructuredBuffer<float> outputBuffer;

[Differentiable]
float countedSquare(float x)
{
    counters[0].add(1);
    return x * x;
}

[Differentiable]
float scaleByPreviousCount(float x)
{
    uint previous = counters[1].add(1);
    return x * float(previous + 1);
}

[Differentiable]
float countedPower(float x)
{
    float result = x;
    for (int i = 0; i < 3; i++)
    {
        counters[2].add(1);
        result = result * x;
    }
    return result;
}

[Differentiable]
float callsCountedSquare(float x)
{
    counters[3].add(1);
    return countedSquare(x) * 2.0;
}

[numthreads(1, 1, 1)]
void computeMain()
{
    // d/dx x^2 at 3 is 6, and d/dx 2x^2 at 3 is 12.
    outputBuffer[0] = fwd_diff(countedSquare)(diffPair(3.0, 1.0)).d;
    outputBuffer[1] = fwd_diff(callsCountedSquare)(diffPair(3.0, 1.0)).d;
    // The first call reads 0 from the counter and scales by 1.
    outputBuffer[2] = fwd_diff(scaleByPreviousCount)(diffPair(5.0, 1.0)).d;
    // d/dx x^4 at 2 is 32.
    outputBuffer[3] = fwd_diff(countedPower)(diffPair(2.0, 1.0)).d;

    // Adding 0 returns the stored value. The CPU target supports only `add` among the
    // `Atomic<T>` members, so the test reads the counters with it.
    outputBuffer[4] = float(counters[0].add(0));
    outputBuffer[5] = float(counters[1].add(0));
    outputBuffer[6] = float(counters[2].add(0));
    outputBuffer[7] = float(counters[3].add(0));

    var square = diffPair(3.0);
    bwd_diff(countedSquare)(square, 1.0);
    outputBuffer[8] = square.d;

    // The primal computation reads 1 from the counter and scales by 2. Running the atomic
    // again in the backward pass would read 2 and give 3.
    var scaled = diffPair(5.0);
    bwd_diff(scaleByPreviousCount)(scaled, 1.0);
    outputBuffer[9] = scaled.d;

    var power = diffPair(2.0);
    bwd_diff(countedPower)(power, 1.0);
    outputBuffer[10] = power.d;

    var nested = diffPair(3.0);
    bwd_diff(callsCountedSquare)(nested, 1.0);
    outputBuffer[11] = nested.d;
}

// CHECK: 6.0
// CHECK-NEXT: 12.0
// CHECK-NEXT: 1.0
// CHECK-NEXT: 32.0
// Each forward derivative ran each of its atomics once: countedSquare ran directly and
// from callsCountedSquare, and the loop in countedPower ran three times.
// CHECK-NEXT: 2.0
// CHECK-NEXT: 1.0
// CHECK-NEXT: 3.0
// CHECK-NEXT: 1.0
// CHECK-NEXT: 6.0
// CHECK-NEXT: 2.0
// CHECK-NEXT: 32.0
// CHECK-NEXT: 12.0
