// An anonymous enum can only be used through its enumerators, so it is always
// unscoped. Declaring one with `enum class`, which requests a scoped enum, is
// an error.

//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK):

enum class
/*CHECK:
     ^^^^^ error E32001
     ^^^^^ an anonymous enum is unscoped, but 'class' declares a scoped enum
*/
{
    Value1,
}

enum class : uint
/*CHECK:
     ^^^^^ error E32001
     ^^^^^ an anonymous enum is unscoped, but 'class' declares a scoped enum
*/
{
    Value2,
}

// An anonymous plain `enum` is valid and unscoped.
enum
{
    Unscoped1,
}

RWStructuredBuffer<int> output;

[numthreads(1, 1, 1)]
void main(uint3 threadId: SV_DispatchThreadID)
{
    output[0] = int(Unscoped1);
}
