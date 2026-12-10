// Compile-time `$for` is accepted silently in the legacy language, deprecated in Slang 2025 and
// 2026, and removed in Slang 202c. The language version comes from `-std`, from a `#language`
// directive, or from a `module` declaration, which upgrades a legacy module to Slang 2025.

//DIAGNOSTIC_TEST:SIMPLE(diag=NONE):-target hlsl -stage compute -entry computeMain
//DIAGNOSTIC_TEST:SIMPLE(diag=NONE):-std 2018 -target hlsl -stage compute -entry computeMain
//DIAGNOSTIC_TEST:SIMPLE(diag=WARN):-std 2025 -target hlsl -stage compute -entry computeMain
//DIAGNOSTIC_TEST:SIMPLE(diag=WARN):-std 2026 -target hlsl -stage compute -entry computeMain
//DIAGNOSTIC_TEST:SIMPLE(diag=ERR):-std 202c -target hlsl -stage compute -entry computeMain -DREMOVED
//DIAGNOSTIC_TEST:SIMPLE(diag=WARN):-target hlsl -stage compute -entry computeMain -DLANGUAGE_2026
//DIAGNOSTIC_TEST:SIMPLE(diag=ERR):-target hlsl -stage compute -entry computeMain -DLANGUAGE_202C -DREMOVED
//DIAGNOSTIC_TEST:SIMPLE(diag=WARN):-target hlsl -stage compute -entry computeMain -DMODULE_DECL

#if defined(LANGUAGE_2026)
#language slang 2026
#elif defined(LANGUAGE_202C)
#language slang 202c
#elif defined(MODULE_DECL)
module compile_time_for;
#endif

RWStructuredBuffer<int> outputBuffer;

[numthreads(1, 1, 1)]
void computeMain()
{
    int sum = 0;

#ifndef REMOVED
    $for (i in Range(4))
/*WARN:
    ^ compile-time '$for' is deprecated
    ^ compile-time '$for' is deprecated and will be removed in Slang 202c; use a 'for' loop with the '[ForceUnroll]' attribute instead.
*/
    {
        sum += i;
    }
#else
    $for (i in Range(4))
/*ERR:
    ^ compile-time '$for' has been removed
    ^ compile-time '$for' has been removed in Slang 202c; use a 'for' loop with the '[ForceUnroll]' attribute instead.
*/
    {
        sum += i;
    }
#endif

    outputBuffer[0] = sum;
}
