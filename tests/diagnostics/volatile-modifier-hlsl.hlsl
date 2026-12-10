// volatile-modifier-hlsl.hlsl

// Tests that HLSL input keeps accepting `volatile` on a global without a diagnostic in
// every language version: HLSL accepts and ignores `volatile`, so the Slang 2026 removal
// of `volatile` from Slang source does not apply to it.

//TEST:SIMPLE(filecheck=CHECK):-stage compute -entry main -target hlsl
//TEST:SIMPLE(filecheck=CHECK):-std 2026 -stage compute -entry main -target hlsl

//CHECK: result code = 0
//CHECK-NEXT: standard error = {
//CHECK-NEXT: }

volatile RWStructuredBuffer<int> outputBuffer;

[numthreads(1, 1, 1)]
void main(uint3 dispatchThreadID : SV_DispatchThreadID)
{
    outputBuffer[0] = 1;
}
