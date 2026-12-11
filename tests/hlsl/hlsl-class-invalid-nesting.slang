//DIAGNOSTIC_TEST:SIMPLE_EX(diag=CHECK): -lang hlsl tests/hlsl/hlsl-class-invalid-nesting.slang -target spirv -no-codegen

// An HLSL `class` follows the nesting rules of `struct`, so it cannot be declared inside an
// interface.

interface IShape
{
    class Nested
//CHECK:  ^^^^^^ declaration not allowed here
//CHECK:  ^^^^^^ HLSL-style class is not allowed here.
    {
        int x;
    };
};
