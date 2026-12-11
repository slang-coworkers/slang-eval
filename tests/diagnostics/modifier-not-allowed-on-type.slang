// Diagnose a declaration modifier written in a type position, instead of
// reporting an internal compiler error.

//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK):

interface IFoo
{
    property float3 X { get; }
    property float Y { get; }
}

struct Foo : IFoo
{
    property override float3 X { get; }
/*CHECK:
             ^^^^^^^^ modifier not allowed
             ^^^^^^^^ modifier 'override' is not allowed here.
*/

    property Y : override float { get; }
/*CHECK:
                 ^^^^^^^^ modifier not allowed
                 ^^^^^^^^ modifier 'override' is not allowed here.
*/
}

float f()
{
    var v : override float = 0;
/*CHECK:
            ^^^^^^^^ modifier not allowed
            ^^^^^^^^ modifier 'override' is not allowed here.
*/
    return v;
}
