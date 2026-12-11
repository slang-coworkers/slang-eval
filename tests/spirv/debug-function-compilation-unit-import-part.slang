// This is a non-test helper file for debug-function-compilation-unit-import.slang (no //TEST:
// directive). It is pulled in via `__include` from debug-function-compilation-unit-import-module.slang,
// so it is part of that module but has no DebugCompilationUnit of its own.

implementing debug_function_compilation_unit_import_module;

public float partFunction(float x)
{
    return x + 1.0;
}
