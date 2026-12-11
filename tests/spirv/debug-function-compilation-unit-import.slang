//TEST:SIMPLE(filecheck=CHECK):-target spirv -entry main -stage fragment -g2 -emit-spirv-directly

// The parent scope of a DebugFunction is the DebugCompilationUnit of the translation unit that
// defines the function. Four source files participate here: this entry-point file, the module it
// `import`s (debug-function-compilation-unit-import-module.slang), a header that module `#include`s
// (debug-function-compilation-unit-import-header.slang), and a file that module `__include`s
// (debug-function-compilation-unit-import-part.slang). The module's functions must use the
// module's compilation unit rather than this file's. The header and the `__include`d file have no
// compilation unit of their own, so the functions declared in them also belong to the module's.

import debug_function_compilation_unit_import_module;

float entryFileFunction(float x)
{
    return x * 0.5;
}

[shader("fragment")]
float4 main(float2 uv : TEXCOORD0) : SV_Target
{
    return float4(moduleFunction(uv.x), headerFunction(uv.y), partFunction(uv.x), entryFileFunction(uv.y));
}

// CHECK-DAG: [[MAIN_FILE:%[0-9]+]] = OpString "{{.*}}debug-function-compilation-unit-import.slang"
// CHECK-DAG: [[MODULE_FILE:%[0-9]+]] = OpString "{{.*}}debug-function-compilation-unit-import-module.slang"
// CHECK-DAG: [[HEADER_FILE:%[0-9]+]] = OpString "{{.*}}debug-function-compilation-unit-import-header.slang"
// CHECK-DAG: [[PART_FILE:%[0-9]+]] = OpString "{{.*}}debug-function-compilation-unit-import-part.slang"
// CHECK-DAG: [[MAIN_SOURCE:%[0-9]+]] = OpExtInst %void %{{[0-9]+}} DebugSource [[MAIN_FILE]] %
// CHECK-DAG: [[MODULE_SOURCE:%[0-9]+]] = OpExtInst %void %{{[0-9]+}} DebugSource [[MODULE_FILE]] %
// CHECK-DAG: [[HEADER_SOURCE:%[0-9]+]] = OpExtInst %void %{{[0-9]+}} DebugSource [[HEADER_FILE]] %
// CHECK-DAG: [[PART_SOURCE:%[0-9]+]] = OpExtInst %void %{{[0-9]+}} DebugSource [[PART_FILE]] %
// CHECK-DAG: [[MAIN_CU:%[0-9]+]] = OpExtInst %void %{{[0-9]+}} DebugCompilationUnit %uint_{{[0-9]+}} %uint_{{[0-9]+}} [[MAIN_SOURCE]] %
// CHECK-DAG: [[MODULE_CU:%[0-9]+]] = OpExtInst %void %{{[0-9]+}} DebugCompilationUnit %uint_{{[0-9]+}} %uint_{{[0-9]+}} [[MODULE_SOURCE]] %

// CHECK-DAG: [[MAIN_NAME:%[0-9]+]] = OpString "main"
// CHECK-DAG: [[ENTRY_FILE_FUNCTION_NAME:%[0-9]+]] = OpString "entryFileFunction"
// CHECK-DAG: [[MODULE_FUNCTION_NAME:%[0-9]+]] = OpString "moduleFunction"
// CHECK-DAG: [[HEADER_FUNCTION_NAME:%[0-9]+]] = OpString "headerFunction"
// CHECK-DAG: [[PART_FUNCTION_NAME:%[0-9]+]] = OpString "partFunction"

// DebugFunction operands: Name, Type, Source, Line, Column, Parent, LinkageName, ...
// CHECK-DAG: OpExtInst %void %{{[0-9]+}} DebugFunction [[MAIN_NAME]] %{{[0-9]+}} [[MAIN_SOURCE]] %uint_{{[0-9]+}} %uint_{{[0-9]+}} [[MAIN_CU]] [[MAIN_NAME]]
// CHECK-DAG: OpExtInst %void %{{[0-9]+}} DebugFunction [[ENTRY_FILE_FUNCTION_NAME]] %{{[0-9]+}} [[MAIN_SOURCE]] %uint_{{[0-9]+}} %uint_{{[0-9]+}} [[MAIN_CU]] [[ENTRY_FILE_FUNCTION_NAME]]
// CHECK-DAG: OpExtInst %void %{{[0-9]+}} DebugFunction [[MODULE_FUNCTION_NAME]] %{{[0-9]+}} [[MODULE_SOURCE]] %uint_{{[0-9]+}} %uint_{{[0-9]+}} [[MODULE_CU]] [[MODULE_FUNCTION_NAME]]
// CHECK-DAG: OpExtInst %void %{{[0-9]+}} DebugFunction [[HEADER_FUNCTION_NAME]] %{{[0-9]+}} [[HEADER_SOURCE]] %uint_{{[0-9]+}} %uint_{{[0-9]+}} [[MODULE_CU]] [[HEADER_FUNCTION_NAME]]
// CHECK-DAG: OpExtInst %void %{{[0-9]+}} DebugFunction [[PART_FUNCTION_NAME]] %{{[0-9]+}} [[PART_SOURCE]] %uint_{{[0-9]+}} %uint_{{[0-9]+}} [[MODULE_CU]] [[PART_FUNCTION_NAME]]
