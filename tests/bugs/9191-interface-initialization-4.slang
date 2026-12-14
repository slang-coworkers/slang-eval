// Valid counterparts to the 9191 interface-initialization tests: code that
// initializes every interface-typed value from a concrete implementation must
// stay diagnostic-free, in both language versions, whether or not a struct
// with an interface field is ever default-initialized.

//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK): -target hlsl -entry computeMain -stage compute -std 2025
//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK): -target spirv -entry computeMain -stage compute -std 2025
//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK): -target hlsl -entry computeMain -stage compute -std 2026
//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK): -target spirv -entry computeMain -stage compute -std 2026

interface IHelper
{
    int getVal();
}

struct HelperImpl1 : IHelper
{
    int storedVal;

    int getVal() { return storedVal; }
}

// A field that carries a concrete initializer can be default-initialized
// through its struct: `{}` picks up the field default.
struct StructWithIfaceDefault
{
    int x;
    IHelper f = { HelperImpl1(1) };
}

struct Outer
{
    StructWithIfaceDefault inner;
    int y;
}

// A bare interface field is fine as long as the struct is only ever
// constructed with an explicit argument.
struct StructWithBareIfaceField
{
    IHelper f;
}

//TEST_INPUT:ubuffer(data=[0 0 0 0], stride=4):out,name=gOutputBuffer
RWStructuredBuffer<int> gOutputBuffer;

[numthreads(4, 1, 1)]
void computeMain(uint3 dispatchThreadID : SV_DispatchThreadID)
{
    IHelper helper = { HelperImpl1(2) };

    StructWithIfaceDefault s = { };
    StructWithIfaceDefault s2 = { 0 };
    Outer o = { };
    StructWithIfaceDefault s3 = StructWithIfaceDefault(0, HelperImpl1(3));
    StructWithBareIfaceField s4 = StructWithBareIfaceField(HelperImpl1(4));

    gOutputBuffer[dispatchThreadID.x] =
        helper.getVal() + s.f.getVal() + s2.f.getVal() + o.inner.f.getVal() +
        s3.f.getVal() + s4.f.getVal();
}
