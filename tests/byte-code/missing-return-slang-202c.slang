//TEST:INTERPRET(filecheck=CHECK):

// The byte-code interpreter shares the front end and IR lowering with every other target, so a
// Slang 202c module with a missing return fails to load instead of running and printing whatever
// value the function happened to leave behind.

#language slang 202c

int returnsOnSomePaths(int x)
{
    if (x > 0)
        return 1;
}

void main()
{
    //CHECK: result code = 1
    //CHECK-NOT: E41010
    //CHECK: error[E41009]
    //CHECK-NOT: f(-1)=
    printf("f(-1)=%d\n", returnsOnSomePaths(-1));
}
