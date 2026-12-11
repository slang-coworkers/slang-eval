//TEST:SIMPLE(filecheck=CHECK):-target spirv -entry main -stage fragment -g2 -emit-spirv-directly

// The entry point `main` is declared in a header that this file `#include`s
// (debug-entry-point-compilation-unit-include-header.slang), and this file also imports a module.
// The header has no compilation unit of its own, so `main` belongs to the compilation unit of this
// file: both its DebugFunction parent and the compilation unit of its DebugEntryPoint must be this
// file's compilation unit rather than the imported module's.

import debug_function_compilation_unit_import_module;

#include "debug-entry-point-compilation-unit-include-header.slang"

// CHECK-DAG: [[MAIN_FILE:%[0-9]+]] = OpString "{{.*}}debug-entry-point-compilation-unit-include.slang"
// CHECK-DAG: [[HEADER_FILE:%[0-9]+]] = OpString "{{.*}}debug-entry-point-compilation-unit-include-header.slang"
// CHECK-DAG: [[MAIN_SOURCE:%[0-9]+]] = OpExtInst %void %{{[0-9]+}} DebugSource [[MAIN_FILE]] %
// CHECK-DAG: [[HEADER_SOURCE:%[0-9]+]] = OpExtInst %void %{{[0-9]+}} DebugSource [[HEADER_FILE]] %
// CHECK-DAG: [[MAIN_CU:%[0-9]+]] = OpExtInst %void %{{[0-9]+}} DebugCompilationUnit %uint_{{[0-9]+}} %uint_{{[0-9]+}} [[MAIN_SOURCE]] %
// CHECK-DAG: [[MAIN_NAME:%[0-9]+]] = OpString "main"

// DebugFunction operands: Name, Type, Source, Line, Column, Parent, LinkageName, ...
// DebugEntryPoint operands: EntryPoint, CompilationUnit, Compiler, Args
// CHECK-DAG: [[MAIN_FUNCTION:%[0-9]+]] = OpExtInst %void %{{[0-9]+}} DebugFunction [[MAIN_NAME]] %{{[0-9]+}} [[HEADER_SOURCE]] %uint_{{[0-9]+}} %uint_{{[0-9]+}} [[MAIN_CU]] [[MAIN_NAME]]
// CHECK-DAG: OpExtInst %void %{{[0-9]+}} DebugEntryPoint [[MAIN_FUNCTION]] [[MAIN_CU]] %
