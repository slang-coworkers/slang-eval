// Language version is a property of each module, and the module that defines a function decides
// whether its missing return is an error. Both runs below therefore report the same diagnostics,
// whichever version the importing module selects: a warning for the Slang 2026 module and an error
// for the Slang 202c module.

//TEST:SIMPLE(filecheck=CHECK): -std 2026 -entry computeMain -stage compute -target hlsl
//TEST:SIMPLE(filecheck=CHECK): -std 202c -entry computeMain -stage compute -target hlsl

// CHECK-NOT: error[
// CHECK: warning[E41010]: non-void function does not return in all cases
// CHECK-NEXT: missing-return-slang-2026-module.slang:5:12
// CHECK-NOT: warning[
// CHECK: error[E41009]: non-void function must return
// CHECK-NEXT: missing-return-slang-202c-module.slang:5:12
// CHECK: non-void function must return in all cases in Slang 202c or later
// CHECK-NOT: warning[

import missing_return_slang_2026_module;
import missing_return_slang_202c_module;

RWStructuredBuffer<int> outputBuffer;

[numthreads(1, 1, 1)]
void computeMain()
{
    outputBuffer[0] = returnsOnSomePathsIn2026(-1) + returnsOnSomePathsIn202c(-1);
}
