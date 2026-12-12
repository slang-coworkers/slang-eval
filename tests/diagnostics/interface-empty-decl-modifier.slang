//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK):

// An empty declaration is skipped as an interface requirement, but the
// attributes attached to it are still validated.
interface IInvalid
{
    [numthreads(1, 1, 1)] ;
/*CHECK:
     ^^^^^^^^^^ E31002
     ^^^^^^^^^^ attribute 'numthreads' is not valid here
*/
}
struct Invalid : IInvalid {}
