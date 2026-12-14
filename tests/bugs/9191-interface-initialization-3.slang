// This test extends 9191-interface-initialization.slang with aggregate shapes
// that used to bypass the interface default-initialization check: arrays of
// interface-typed values, and the interface-typed field default that a
// synthesized constructor produces under Slang 2026.

//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK): -target hlsl -entry computeMain -stage compute -std 2025 -DEXPECT_ERROR=0
//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK): -target spirv -entry computeMain -stage compute -std 2025 -DEXPECT_ERROR=0
//DIAGNOSTIC_TEST:SIMPLE(diag=CHECKERR): -target hlsl -entry computeMain -stage compute -std 2026 -DEXPECT_ERROR=1
//DIAGNOSTIC_TEST:SIMPLE(diag=CHECKERR): -target spirv -entry computeMain -stage compute -std 2026 -DEXPECT_ERROR=1

interface IHelper
{
    int getVal();
}

struct HelperImpl1 : IHelper
{
    int storedVal;

    int getVal() { return storedVal; }
}

// An array of interface-typed values has no default: every element would
// have to be zero-initialized, so an empty or partial initializer list is
// rejected.
void testArrays(int val)
{
#if EXPECT_ERROR

    IHelper arr[4] = { };
//CHECKERR:          ^ cannot initialize an interface variable with defaults
//CHECKERR:          ^ initializing an interface variable with defaults is not supported. Please provide a compatible initializer or leave the variable uninitialized

    IHelper arr2[4] = { HelperImpl1(val) };
//CHECKERR:           ^ cannot initialize an interface variable with defaults
//CHECKERR:           ^ initializing an interface variable with defaults is not supported. Please provide a compatible initializer or leave the variable uninitialized

#else

    IHelper arr[4] = { };
//CHECK:             ^ initializing an interface variable with defaults is deprecated and may cause unexpected behavior
//CHECK:             ^ initializing an interface variable with defaults is deprecated and may cause unexpected behavior. Please provide a compatible initializer or leave the variable uninitialized

    IHelper arr2[4] = { HelperImpl1(val) };
//CHECK:              ^ initializing an interface variable with defaults is deprecated and may cause unexpected behavior
//CHECK:              ^ initializing an interface variable with defaults is deprecated and may cause unexpected behavior. Please provide a compatible initializer or leave the variable uninitialized

#endif
}

// A struct field of array-of-interface type gets a synthesized member default;
// default-initializing it (leaving the field out of the initializer list) is
// rejected the same way. This shape only completes checking under legacy
// rules, where interfaces still default-initialize (with a warning).
struct StructWithIfaceArrayField
{
    int x;

#if !EXPECT_ERROR
    IHelper arr[2];
//CHECK:       ^ initializing an interface variable with defaults is deprecated and may cause unexpected behavior
//CHECK:       ^ initializing an interface variable with defaults is deprecated and may cause unexpected behavior. Please provide a compatible initializer or leave the variable uninitialized
#endif
}

void testStructs(int val)
{
#if !EXPECT_ERROR
    StructWithIfaceArrayField s = { val };
#endif
}

// A struct that explicitly claims default-initializability cannot honor that
// claim with an interface-typed field: the field's synthesized default has to
// zero-initialize the existential value.
struct DefaultInitializableWithIfaceField : IDefaultInitializable
{
#if EXPECT_ERROR

    IHelper ifaceField;
/*CHECKERR:
    ^^^^^^^ cannot initialize an interface variable with defaults
    ^^^^^^^ initializing an interface variable with defaults is not supported. Please provide a compatible initializer or leave the variable uninitialized
*/

#else

    IHelper ifaceField;
/*CHECK:
    ^^^^^^^ initializing an interface variable with defaults is deprecated and may cause unexpected behavior
    ^^^^^^^ initializing an interface variable with defaults is deprecated and may cause unexpected behavior. Please provide a compatible initializer or leave the variable uninitialized
*/

#endif
}

//TEST_INPUT:ubuffer(data=[0 0 0 0], stride=4):out,name=gOutputBuffer
RWStructuredBuffer<int> gOutputBuffer;

[numthreads(4, 1, 1)]
void computeMain(uint3 dispatchThreadID : SV_DispatchThreadID)
{
    uint tid = dispatchThreadID.x;
    IHelper helper = HelperImpl1(int(tid));
    gOutputBuffer[tid] = helper.getVal();
}
