// The command line recorded in a SPIR-V DebugEntryPoint describes the effective options of the
// compilation in canonical spelling: the requested debug level, and the other options supplied,
// in any order.

//TEST:SIMPLE(filecheck=CHECK): -target spirv -lang slang -profile glsl_460 -g3 -gdwarf -O0 -minimum-slang-optimization -line-directive-mode glsl -emit-spirv-directly

// CHECK: OpString "-target spirv
// CHECK-DAG: {{ }}-g3
// CHECK-DAG: {{ }}-gdwarf
// CHECK-DAG: {{ }}-lang slang
// CHECK-DAG: {{ }}-profile glsl_460
// CHECK-DAG: {{ }}-O0
// CHECK-DAG: {{ }}-minimum-slang-optimization
// CHECK-DAG: {{ }}-line-directive-mode glsl
// CHECK-DAG: {{ }}-emit-spirv-directly
// CHECK: -stage compute -entry main"

// Options whose stored values differ from their command-line operands are spelled back in their
// command-line form: a bare `-g` is the standard level, and the counter width is given in bits.

//TEST:SIMPLE(filecheck=SPELL): -target spirv -g -fvk-b-shift 3 all -fvk-bind-globals 2 3 -Wall -Wno-30081 -std 2026 -fp-mode fast -trace-coverage-counter-width 32 -Xglslang -fauto-map-locations

// SPELL: OpString "-target spirv
// SPELL-DAG: {{ }}-g2
// SPELL-DAG: {{ }}-fvk-b-shift 3 all
// SPELL-DAG: {{ }}-fvk-bind-globals 2 3
// SPELL-DAG: {{ }}-Wall
// SPELL-DAG: {{ }}-Wno-30081
// SPELL-DAG: {{ }}-std 2026
// SPELL-DAG: {{ }}-fp-mode fast
// SPELL-DAG: {{ }}-trace-coverage-counter-width 32
// SPELL-DAG: {{ }}-Xglslang -fauto-map-locations
// SPELL: -stage compute -entry main"

[shader("compute")]
[numthreads(1, 1, 1)]
void main()
{
}
