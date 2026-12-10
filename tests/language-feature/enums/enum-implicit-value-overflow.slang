// An enumerator whose implicit value overflows the tag type of its enum wraps
// around the way a cast to the tag type does: one more than the maximum is the
// minimum, and a flag shifted past the width of the tag type is 0. The
// overflow warning itself is checked by
// tests/diagnostics/enum-implicit-value-overflow.slang.

//TEST:COMPARE_COMPUTE(filecheck-buffer=CHECK):-cpu -output-using-type -Xslang -Wno-32004

enum IntEnum
{
    Max = 2147483647,
    Wrapped,
    AfterWrapped,
}

enum UInt8Enum : uint8_t
{
    Max = 255,
    Wrapped,
    AfterWrapped,
}

enum Int64Enum : int64_t
{
    Max = 9223372036854775807,
    Wrapped,
}

enum UInt64Enum : uint64_t
{
    Max = 0xFFFFFFFFFFFFFFFFull,
    Wrapped,
}

enum BoolEnum : bool
{
    No,
    Yes,
    Wrapped,
}

[Flags]
enum IntFlags
{
    Bit30 = 0x40000000,
    Bit31,
    Wrapped,
    AfterWrapped,
}

[Flags]
enum UInt8Flags : uint8_t
{
    Bit6 = 0x40,
    Bit7,
    Wrapped,
    None = 0,
    BitAfterNone,
}

// Once a flag has shifted out, the following implicit flags stay 0 rather than
// starting again at 1.
[Flags]
enum UInt64Flags : uint64_t
{
    Bit63 = 0x8000000000000000ull,
    Wrapped,
    AfterWrapped,
}

//TEST_INPUT:ubuffer(data=[0 0 0 0 0 0 0 0 0 0 0 0 0 0 0], stride=4):out,name=outputBuffer
RWStructuredBuffer<int> outputBuffer;

[numthreads(1, 1, 1)]
void computeMain()
{
    // CHECK: type: int32_t
    // CHECK-NEXT: {{^}}-2147483648{{$}}
    outputBuffer[0] = (int)IntEnum::Wrapped;
    // CHECK-NEXT: {{^}}-2147483647{{$}}
    outputBuffer[1] = (int)IntEnum::AfterWrapped;
    // CHECK-NEXT: {{^}}0{{$}}
    outputBuffer[2] = (int)UInt8Enum::Wrapped;
    // CHECK-NEXT: {{^}}1{{$}}
    outputBuffer[3] = (int)UInt8Enum::AfterWrapped;
    // CHECK-NEXT: {{^}}1{{$}}
    outputBuffer[4] = (int64_t)Int64Enum::Wrapped == (-9223372036854775807 - 1) ? 1 : 0;
    // CHECK-NEXT: {{^}}1{{$}}
    outputBuffer[5] = (uint64_t)UInt64Enum::Wrapped == 0 ? 1 : 0;
    // CHECK-NEXT: {{^}}1{{$}}
    outputBuffer[6] = (int)BoolEnum::Wrapped;
    // CHECK-NEXT: {{^}}-2147483648{{$}}
    outputBuffer[7] = (int)IntFlags::Bit31;
    // CHECK-NEXT: {{^}}0{{$}}
    outputBuffer[8] = (int)IntFlags::Wrapped;
    // CHECK-NEXT: {{^}}0{{$}}
    outputBuffer[9] = (int)IntFlags::AfterWrapped;
    // CHECK-NEXT: {{^}}128{{$}}
    outputBuffer[10] = (int)UInt8Flags::Bit7;
    // CHECK-NEXT: {{^}}0{{$}}
    outputBuffer[11] = (int)UInt8Flags::Wrapped;
    // CHECK-NEXT: {{^}}1{{$}}
    outputBuffer[12] = (int)UInt8Flags::BitAfterNone;
    // CHECK-NEXT: {{^}}1{{$}}
    outputBuffer[13] = (uint64_t)UInt64Flags::AfterWrapped == 0 ? 1 : 0;
}
