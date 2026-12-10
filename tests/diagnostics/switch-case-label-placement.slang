//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK):

// Tests that `case` and `default` labels are accepted only as direct statements of a
// `switch` body. A label inside a block, an `if`, or a loop nested in the switch body is
// rejected, as is a label outside of any `switch`, each with exactly one error.

RWStructuredBuffer<int> output;

void caseInNestedBlock(int x)
{
    switch (x)
    {
    case 0:
        {
        case 0:
/*CHECK:
        ^^^^ 'case' not allowed outside of a 'switch' statement's direct body
*/
            output[0] = 1;
        }
        break;
    }
}

// A block directly in the switch body does not make its labels part of the switch,
// even when their values are unique.
void caseInBareBlock(int x)
{
    switch (x)
    {
    case 0:
        break;
    {
    case 1:
/*CHECK:
    ^^^^ 'case' not allowed outside of a 'switch' statement's direct body
*/
        output[0] = 1;
        break;
    }
    }
}

void caseUnderStatementLabel(int x)
{
    switch (x)
    {
    case 0:
        break;
    next: case 1:
/*CHECK:
          ^^^^ 'case' not allowed outside of a 'switch' statement's direct body
*/
        output[0] = 1;
        break;
    }
}

void caseInNestedIf(uint2 tid)
{
    switch (int(tid.x))
    {
    case 0:
        output[0] = 1;
        if (tid.y == 0)
        {
        case 1:
/*CHECK:
        ^^^^ 'case' not allowed outside of a 'switch' statement's direct body
*/
            output[0] = 2;
        }
        break;
    }
}

void caseAsIfBody(int x)
{
    switch (x)
    {
    case 0:
        if (x > 0)
            case 1:
/*CHECK:
            ^^^^ 'case' not allowed outside of a 'switch' statement's direct body
*/
        output[0] = 1;
        break;
    }
}

void defaultInNestedLoop(int x)
{
    switch (x)
    {
    case 0:
        for (int i = 0; i < 2; i++)
        {
        default:
/*CHECK:
        ^^^^^^^ 'default' not allowed outside of a 'switch' statement's direct body
*/
            output[i] = i;
        }
        break;
    }
}

void labelsOutsideSwitch(int x)
{
    case 0:
/*CHECK:
    ^^^^ 'case' not allowed outside of a 'switch' statement's direct body
*/
    default:
/*CHECK:
    ^^^^^^^ 'default' not allowed outside of a 'switch' statement's direct body
*/
    output[0] = x;
}

// Labels placed directly in a switch body produce no diagnostics, including a label
// followed by a block and the labels of a `switch` nested inside a case.
void labelsDirectlyInSwitchBody(int x, int y)
{
    switch (x)
    {
    case 0:
    case 1:
        {
            output[0] = 1;
        }
        break;
    case 2:
        switch (y)
        {
        case 0:
            output[1] = 2;
            break;
        default:
            break;
        }
        break;
    default:
        break;
    }
}
