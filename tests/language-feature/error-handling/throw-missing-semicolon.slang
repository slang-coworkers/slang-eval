//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK):

// A `throw` statement ends with `;`, like `return`.

enum MyError
{
    Negative
};

int throwBeforeStatement(int n) throws MyError
{
    if (n < 0) throw MyError.Negative

    return n;
/*CHECK:
    ^^^^^^ unexpected token
    ^^^^^^ unexpected identifier, expected ';'
*/
}

int throwAtEndOfBlock(int n) throws MyError
{
    if (n < 0)
    {
        throw MyError.Negative
    }
/*CHECK:
    ^ unexpected token
    ^ unexpected '}', expected ';'
*/
    return n;
}
