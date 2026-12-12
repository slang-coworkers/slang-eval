//TEST:SIMPLE(filecheck=SM75): -target ptx -entry computeMain -capability cuda_sm_8_0 -Xnvrtc -arch=compute_75
//TEST:SIMPLE(filecheck=SM75): -target ptx -entry computeMain -capability cuda_sm_8_0 -Xnvrtc --gpu-architecture=compute_75
//TEST:SIMPLE(filecheck=SM75): -target ptx -entry computeMain -capability cuda_sm_8_0 -Xnvrtc -arch -Xnvrtc compute_75
//TEST:SIMPLE(filecheck=SM75): -target ptx -entry computeMain -capability cuda_sm_8_0 -Xnvrtc --gpu-architecture -Xnvrtc compute_75
//TEST:SIMPLE(filecheck=SM75): -target ptx -entry computeMain -capability cuda_sm_8_0 -Xnvrtc --fmad=false -Xnvrtc -arch=compute_75
//TEST:SIMPLE(filecheck=SM86): -target ptx -entry computeMain -capability cuda_sm_8_0 -Xnvrtc --gpu-architecture -Xnvrtc compute_86 -Xnvrtc --fmad=false
//TEST:SIMPLE(filecheck=SM80): -target ptx -entry computeMain -capability cuda_sm_7_0 -Xnvrtc -arch=compute_80
//TEST:SIMPLE(filecheck=SM80): -target ptx -entry computeMain -capability cuda_sm_8_0
//TEST:SIMPLE(filecheck=SM80): -target ptx -entry computeMain -capability cuda_sm_8_0 -Xnvrtc -DTEST_ARCH=compute_75

// An explicit NVRTC architecture must replace Slang's derived architecture, whether it is lower
// or higher. Use established architectures so this test does not need the latest CUDA toolkit.
// Require empty diagnostics: newer NVRTC accepts duplicate architecture options with a warning,
// while older NVRTC rejects them. Checking only the PTX target would miss the newer behavior.
// The final two cases check that capability-derived selection still works without an override.
// The two cases with --fmad=false are composition guards: an argument for the same tool that
// arrives in another -X block must not disturb the explicit architecture, and on the command
// line the -X blocks all land on the session's option set, so these pin the within-level half
// of the composition. The across-level half (session arguments plus linkWithOptions arguments)
// is covered by unit-test-downstream-args and the link-time-options unit tests, since the
// command line has no link-time option level.

[shader("compute")]
[numthreads(1, 1, 1)]
void computeMain()
{
}

// SM75: result code = 0
// SM75-NEXT: standard error = {
// SM75-NEXT: }
// SM75: .target sm_75

// SM80: result code = 0
// SM80-NEXT: standard error = {
// SM80-NEXT: }
// SM80: .target sm_80

// SM86: result code = 0
// SM86-NEXT: standard error = {
// SM86-NEXT: }
// SM86: .target sm_86
