// An enumerator without an explicit value takes one more than the previous
// value (the next bit in a `[Flags]` enum). When that value does not fit in
// the tag type of the enum, we warn on the enumerator. Once an implicit value
// overflows, every implicit value after it overflows too, up to the next
// explicit value.

//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK):

enum IntEnum
{
    Max = 2147483647,
    Wrapped,
/*CHECK:
    ^^^^^^^ warning E32004
    ^^^^^^^ implicit value of enumerator 'Wrapped' overflows its tag type 'int'
*/
    AfterWrapped,
/*CHECK:
    ^^^^^^^^^^^^ implicit enumerator value overflows the tag type
    ^^^^^^^^^^^^ implicit value of enumerator 'AfterWrapped' overflows its tag type 'int'
*/
    Reset = 0,
    AfterReset,
}

enum UIntEnum : uint
{
    Max = 0xFFFFFFFF,
    Wrapped,
/*CHECK:
    ^^^^^^^ implicit enumerator value overflows the tag type
    ^^^^^^^ implicit value of enumerator 'Wrapped' overflows its tag type 'uint'
*/
}

enum Int8Enum : int8_t
{
    Max = 127,
    Wrapped,
/*CHECK:
    ^^^^^^^ implicit enumerator value overflows the tag type
    ^^^^^^^ implicit value of enumerator 'Wrapped' overflows its tag type 'int8_t'
*/
}

enum Int64Enum : int64_t
{
    Max = 9223372036854775807,
    Wrapped,
/*CHECK:
    ^^^^^^^ implicit enumerator value overflows the tag type
    ^^^^^^^ implicit value of enumerator 'Wrapped' overflows its tag type 'int64_t'
*/
}

enum UInt64Enum : uint64_t
{
    Max = 0xFFFFFFFFFFFFFFFFull,
    Wrapped,
/*CHECK:
    ^^^^^^^ implicit enumerator value overflows the tag type
    ^^^^^^^ implicit value of enumerator 'Wrapped' overflows its tag type 'uint64_t'
*/
}

enum BoolEnum : bool
{
    No,
    Yes,
    Wrapped,
/*CHECK:
    ^^^^^^^ implicit enumerator value overflows the tag type
    ^^^^^^^ implicit value of enumerator 'Wrapped' overflows its tag type 'bool'
*/
    AfterWrapped,
/*CHECK:
    ^^^^^^^^^^^^ implicit enumerator value overflows the tag type
    ^^^^^^^^^^^^ implicit value of enumerator 'AfterWrapped' overflows its tag type 'bool'
*/
}

// The ninth flag is shifted out of the eight bits of `uint8_t`.
[Flags]
enum UInt8Flags : uint8_t
{
    Bit0,
    Bit1,
    Bit2,
    Bit3,
    Bit4,
    Bit5,
    Bit6,
    Bit7,
    Wrapped,
/*CHECK:
    ^^^^^^^ implicit enumerator value overflows the tag type
    ^^^^^^^ implicit value of enumerator 'Wrapped' overflows its tag type 'uint8_t'
*/
    AfterWrapped,
/*CHECK:
    ^^^^^^^^^^^^ implicit enumerator value overflows the tag type
    ^^^^^^^^^^^^ implicit value of enumerator 'AfterWrapped' overflows its tag type 'uint8_t'
*/
    None = 0,
    BitAfterNone,
}

// The sign bit of a signed tag type holds a flag like any other bit.
[Flags]
enum IntFlags
{
    Bit30 = 0x40000000,
    Bit31,
    Wrapped,
/*CHECK:
    ^^^^^^^ implicit enumerator value overflows the tag type
    ^^^^^^^ implicit value of enumerator 'Wrapped' overflows its tag type 'int'
*/
}

// A maximal value that no implicit enumerator follows is not an overflow.
enum MaxIsLast
{
    Zero,
    Max = 2147483647,
}

// An explicit value after a maximal value is not an overflow.
enum ExplicitAfterMax : uint8_t
{
    Max = 255,
    Zero = 0,
    One,
}
