// A container output (`.slang-module` or `.zip`) that cannot be written reports E00004 and fails
// the compile, just as an ordinary target output does. Every output path below is inside a
// directory that does not exist, so the final file write fails. The host-callable case fails
// earlier, while filtering the container, because a loaded shared library has no blob form.

//DIAGNOSTIC_TEST:SIMPLE(filecheck=MODULE):-o tests/diagnostics/command-line/cannot-write-container-output-missing-dir/out.slang-module
//DIAGNOSTIC_TEST:SIMPLE(filecheck=ZIP):-target spirv -entry main -stage fragment -o tests/diagnostics/command-line/cannot-write-container-output-missing-dir/out.zip
//DIAGNOSTIC_TEST:SIMPLE(filecheck=SKIP):-skip-codegen -o tests/diagnostics/command-line/cannot-write-container-output-missing-dir/out.slang-module
//DIAGNOSTIC_TEST:SIMPLE(filecheck=HOST):-target host-callable -entry computeMain -stage compute -o tests/diagnostics/command-line/cannot-write-container-output-missing-dir/out.zip

float4 main() : SV_Target
{
    return float4(0.0);
}

[numthreads(1, 1, 1)]
void computeMain()
{
}

//MODULE: result code = -1
//MODULE: error[E00004]: cannot write output file 'tests/diagnostics/command-line/cannot-write-container-output-missing-dir/out.slang-module'
//MODULE-NOT: error[

//ZIP: result code = -1
//ZIP: error[E00004]: cannot write output file 'tests/diagnostics/command-line/cannot-write-container-output-missing-dir/out.zip'
//ZIP-NOT: error[

//SKIP: result code = -1
//SKIP: error[E00004]: cannot write output file 'tests/diagnostics/command-line/cannot-write-container-output-missing-dir/out.slang-module'
//SKIP-NOT: error[

//HOST: result code = -1
//HOST: error[E00004]: cannot write output file 'tests/diagnostics/command-line/cannot-write-container-output-missing-dir/out.zip'
//HOST-NOT: error[
