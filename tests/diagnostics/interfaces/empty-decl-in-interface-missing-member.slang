// Empty declarations in an interface are not requirements, but the real
// requirements around them still are: a conforming type that omits one is
// diagnosed for that member only, and not for an unnamed member.

//DIAGNOSTIC_TEST:SIMPLE(diag=CHK):

interface IBar
{
    ;
    int first();
    ;;
    int second();
//CHK:  ^^^^^^ see declaration of 'second'
    ;
}

struct Bar : IBar
//CHK:       ^^^^ error E38100
//CHK:       ^^^^ type 'Bar' does not provide required interface member 'second'
{
    int first() { return 1; }
}
