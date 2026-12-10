//TEST:COMPARE_COMPUTE(filecheck-buffer=CHECK):-cpu -output-using-type

// A `throw` statement consumes its terminating `;`, so an unbraced `throw`
// can be the body of an `if` that is followed by `else`, and the body of a
// `do` that is followed by `catch`.

//TEST_INPUT:ubuffer(data=[0 0 0 0], stride=4):out,name=outputBuffer
RWStructuredBuffer<int> outputBuffer;

enum MyError
{
    Negative,
    TooLarge
}

int checkRange(int n) throws MyError
{
    if (n < 0) throw MyError.Negative; else if (n > 100) throw MyError.TooLarge; else return n;
}

int errorCode(MyError e)
{
    return e == MyError.Negative ? -1 : -2;
}

int runCheckRange(int n)
{
    int r = 0;
    do
    {
        r = try checkRange(n);
    }
    catch (e : MyError)
    {
        r = errorCode(e);
    }
    return r;
}

int catchUnbracedThrow()
{
    int r = 0;
    do throw MyError.TooLarge; catch (e : MyError)
    {
        r = errorCode(e);
    }
    return r;
}

[numthreads(1, 1, 1)]
void computeMain()
{
    // CHECK: 5
    outputBuffer[0] = runCheckRange(5);
    // CHECK-NEXT: -1
    outputBuffer[1] = runCheckRange(-3);
    // CHECK-NEXT: -2
    outputBuffer[2] = runCheckRange(200);
    // CHECK-NEXT: -2
    outputBuffer[3] = catchUnbracedThrow();
}
