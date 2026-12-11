//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK):-target hlsl -stage compute -entry computeMain

// The declarators of a group come into scope one at a time, as if each were its own
// declaration statement, so an initializer can refer to the declarators before it but not to
// its own declarator or to the declarators after it.

RWStructuredBuffer<int> outputBuffer;

void usedBeforeLaterDeclarator()
{
    int k = j, j = 1;
//CHECK:    ^ undefined identifier
//CHECK:    ^ undefined identifier 'j'.
    outputBuffer[0] = k + j;
}

void usedBeforeLaterDeclaratorAndLessThan()
{
    int k = j < 2, j = 1;
//CHECK:    ^ undefined identifier
//CHECK:    ^ undefined identifier 'j'.
    outputBuffer[1] = k + j;
}

void usedInOwnDeclarator()
{
    int j = j, k = 1;
//CHECK:    ^ undefined identifier
//CHECK:    ^ undefined identifier 'j'.
    outputBuffer[2] = j + k;
}

void usedBeforeLaterDeclaratorInForInit()
{
    for (int k = j, j = 1; k < 1; k++)
//CHECK:         ^ undefined identifier
//CHECK:         ^ undefined identifier 'j'.
        outputBuffer[4] = k + j;
}

void usedBeforeGroup()
{
    int a = b;
//CHECK:    ^ undefined identifier
//CHECK:    ^ undefined identifier 'b'.
    int b = 1, c = 2;
    outputBuffer[3] = a + b + c;
}

[numthreads(1, 1, 1)]
void computeMain()
{
    usedBeforeLaterDeclarator();
    usedBeforeLaterDeclaratorAndLessThan();
    usedInOwnDeclarator();
    usedBeforeLaterDeclaratorInForInit();
    usedBeforeGroup();
}
