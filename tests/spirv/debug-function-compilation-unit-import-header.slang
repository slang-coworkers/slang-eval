// This is a non-test helper file for debug-function-compilation-unit-import.slang (no //TEST:
// directive). It is pulled in via `#include` from debug-function-compilation-unit-import-module.slang,
// so it has a DebugSource but no DebugCompilationUnit of its own.

public float headerFunction(float x)
{
    return x * 2.0;
}
