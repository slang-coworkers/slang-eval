// This is a non-test helper module for debug-function-compilation-unit-import.slang (no //TEST:
// directive). It is `import`ed by the entry-point file, `#include`s a header, and `__include`s a
// file that implements this module.
module debug_function_compilation_unit_import_module;

#include "debug-function-compilation-unit-import-header.slang"
__include "debug-function-compilation-unit-import-part.slang";

public float moduleFunction(float x)
{
    return headerFunction(x) + partFunction(x);
}
