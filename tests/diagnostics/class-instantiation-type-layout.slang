//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK):-target spirv -no-codegen

// A Slang `class` is a reference type with no type layout, so a global shader parameter of
// class type is diagnosed instead of being laid out.

class X { int a; };
X x;
//CHECK: class types are not supported in type layout
//CHECK: class type 'X' is not supported; use 'struct' instead
