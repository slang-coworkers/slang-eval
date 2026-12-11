//TEST:COMPARE_COMPUTE(filecheck-buffer=CHECK):-cpu -output-using-type
//TEST:COMPARE_COMPUTE(filecheck-buffer=CHECK):-vk -output-using-type

// A `try` on a call to a generic function whose error type is a generic parameter checks the
// error type as substituted at the call site, so it matches the caller's error type and the
// error type of an enclosing `catch`.

//TEST_INPUT:ubuffer(data=[0 0 0], stride=4):out,name=outputBuffer
RWStructuredBuffer<int> outputBuffer;

enum MyError
{
    Failed = 3
}

int throwIf<E>(E error, bool shouldThrow) throws E
{
    if (shouldThrow)
        throw error;
    return 5;
}

int callThrowIf(bool shouldThrow) throws MyError
{
    return try throwIf(MyError.Failed, shouldThrow);
}

[numthreads(1, 1, 1)]
void computeMain()
{
    do
    {
        outputBuffer[0] = try callThrowIf(false);
    }
    catch (err: MyError)
    {
        outputBuffer[0] = 100;
    }

    do
    {
        outputBuffer[1] = try callThrowIf(true);
    }
    catch (err: MyError)
    {
        outputBuffer[1] = reinterpret<int>(err);
    }

    do
    {
        outputBuffer[2] = try throwIf(MyError.Failed, true);
    }
    catch (err: MyError)
    {
        outputBuffer[2] = reinterpret<int>(err) + 10;
    }
}

// CHECK: 5
// CHECK-NEXT: 3
// CHECK-NEXT: 13
