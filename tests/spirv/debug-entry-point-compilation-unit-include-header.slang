// This is a non-test helper file for debug-entry-point-compilation-unit-include.slang (no //TEST:
// directive). It is pulled in via `#include` from that file and declares its entry point.

[shader("fragment")]
float4 main(float2 uv : TEXCOORD0) : SV_Target
{
    return float4(moduleFunction(uv.x), 0.0, 0.0, 1.0);
}
