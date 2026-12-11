// A declarator in a declaration group is in scope for the initializers of the declarators after
// it. The parser resolves a name followed by `<` while it parses, to decide whether the `<` is a
// comparison or opens generic arguments, so that name must already be visible when the later
// initializer is parsed.

//TEST:COMPARE_COMPUTE(filecheck-buffer=CHECK):-cpu -output-using-type
//TEST:COMPARE_COMPUTE(filecheck-buffer=CHECK):-vk -output-using-type

//TEST_INPUT: set outputBuffer = out ubuffer(data=[1 5 0 0 0 0 0 0 0 0 0 0], stride=4)
RWStructuredBuffer<int> outputBuffer;

int gen<let N : int>()
{
    return N;
}

// A local `m` in `computeMain` shadows this generic function.
int m<let N : int>()
{
    return N;
}

static const int J = 1, K = J < 2;

[numthreads(1, 1, 1)]
void computeMain()
{
    int j = outputBuffer[0], k = j < 2;
    outputBuffer[2] = k;

    int a = outputBuffer[0], b = outputBuffer[1], c = a + (b < 2);
    outputBuffer[3] = c;

    // No earlier declarator is named `gen`, so `gen<3>` is still a generic application.
    int g0 = outputBuffer[0], g = gen<3>();
    outputBuffer[4] = g;

    // The local `m` shadows the generic function, so `m < 2` is a comparison.
    int m = outputBuffer[1], n = m < 2;
    outputBuffer[5] = n;

    struct S
    {
        int x;
        static const int N = 1;
    } s = { S::N < 2 }, t = { s.x < 2 };
    outputBuffer[6] = s.x + t.x;

    struct R
    {
        int x;
        static const int N = 1;
    } r = { R::N < 2 };
    outputBuffer[7] = r.x;

    int sum = 0;
    for (int i = 0, e = i < 2; i < 3; i++)
        sum += e;
    outputBuffer[8] = sum;

    outputBuffer[9] = K;

    // A declarator is not in scope before its own declaration point, so `p` reads the outer `o`.
    int o = 8;
    {
        int p = o, o = 1;
        outputBuffer[10] = p + o;
    }

    // The earlier `gen<3>()` above still names the generic function, not this later local.
    int gen = outputBuffer[0], h = gen < 2;
    outputBuffer[11] = h;
}

// CHECK: 1
// CHECK-NEXT: 5
// CHECK-NEXT: 1
// CHECK-NEXT: 1
// CHECK-NEXT: 3
// CHECK-NEXT: 0
// CHECK-NEXT: 2
// CHECK-NEXT: 1
// CHECK-NEXT: 3
// CHECK-NEXT: 1
// CHECK-NEXT: 9
// CHECK-NEXT: 1
