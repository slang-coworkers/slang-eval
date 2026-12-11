//TEST:SIMPLE(filecheck=CHECK): -target spirv -g2 -emit-spirv-directly -Xnvrtc -DSESSION_A -Xnvrtc -DSESSION_B

// The session's downstream arguments reach the target program once, in the order given, even
// though the target and the module are both created from the session. The descriptive command line
// in the SPIR-V debug info records every stored downstream argument, so a second copy would show
// up after the first. Composition with target and link-time arguments needs the API and is covered
// by the `linkTimeDownstreamArgs*` unit tests.

// CHECK: OpString "-target spirv
// CHECK-SAME: -Xnvrtc -DSESSION_A -Xnvrtc -DSESSION_B
// CHECK-NOT: -Xnvrtc

[shader("compute")]
[numthreads(1, 1, 1)]
void computeMain()
{
}
