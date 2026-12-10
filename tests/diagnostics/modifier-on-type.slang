// Test that a declaration modifier written where a type is expected is reported
// as a user error rather than an internal compiler error, and that the type
// expression still denotes its base type so that uses of it check cleanly.

//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK):

// The `volatile` keyword parses into two modifiers; it is reported once.
typedef volatile float VolatileFloat;
//CHECK:         ^^^^^ modifier not allowed
//CHECK:         ^^^^^ modifier 'volatile' is not allowed here.

typedef static int StaticInt;
//CHECK:^^^^^^ modifier not allowed
//CHECK:^^^^^^ modifier 'static' is not allowed here.

typealias GroupSharedInt = groupshared int;
//CHECK:                   ^^^^^^^^^^^ modifier not allowed
//CHECK:                   ^^^^^^^^^^^ modifier 'groupshared' is not allowed here.

typedef const int ConstInt;
//CHECK:^^^^^ invalid 'const' usage
//CHECK:^^^^^ cannot use 'const' as a type modifier

// A rejected modifier does not prevent the remaining type modifiers from applying.
typedef volatile row_major float4x4 VolatileRowMajor;
//CHECK:         ^^^^^^^^^ modifier not allowed
//CHECK:         ^^^^^^^^^ modifier 'volatile' is not allowed here.

float useTypes(VolatileFloat a, StaticInt b, GroupSharedInt c, ConstInt d, VolatileRowMajor m)
{
    return a + b + c + d + m[0][0] + (volatile float)a;
//CHECK:                                       ^^^^^ modifier not allowed
//CHECK:                                       ^^^^^ modifier 'volatile' is not allowed here.
}
