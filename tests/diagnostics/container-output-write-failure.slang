// Container outputs (.slang-module, .zip) that cannot be written must fail the compile with
// the same E00004 diagnostic as an ordinary target output, not exit silently.

//DIAGNOSTIC_TEST:SIMPLE(filecheck=CHECK_MODULE): -o nonexistent-dir/container-output-write-failure.slang-module
//DIAGNOSTIC_TEST:SIMPLE(filecheck=CHECK_SKIP): -skip-codegen -o nonexistent-dir/container-output-write-failure.slang-module
//DIAGNOSTIC_TEST:SIMPLE(filecheck=CHECK_ZIP): -target spirv -entry main -stage fragment -o nonexistent-dir/container-output-write-failure.zip

// CHECK_MODULE: error[E00004]: cannot write output file
// CHECK_SKIP: error[E00004]: cannot write output file
// CHECK_ZIP: error[E00004]: cannot write output file

float4 main() : SV_Target
{
    return float4(0.0);
}
