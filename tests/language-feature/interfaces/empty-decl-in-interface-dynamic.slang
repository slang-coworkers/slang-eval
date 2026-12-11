// An interface with empty declarations between its requirements can be used
// for dynamic dispatch: conformance checking accepts the conforming type, and
// the lowered interface and witness table hold only the real requirements.

//TEST(compute):COMPARE_COMPUTE_EX(filecheck-buffer=CHECK):-cpu -compute -output-using-type
//TEST(compute):COMPARE_COMPUTE_EX(filecheck-buffer=CHECK):-vk -compute -output-using-type

interface IBar
{
    ;
    int first();
    ;;
    property int X { get; };
}

struct Bar : IBar
{
    int first() { return 10; }
    property int X { get { return 5; } }
}

//TEST_INPUT: set inBuffer = new StructuredBuffer<IBar>[new Bar{}];
StructuredBuffer<IBar> inBuffer;

//TEST_INPUT: set outputBuffer = out ubuffer(data=[0 0 0 0], stride=4);
RWStructuredBuffer<int> outputBuffer;

//TEST_INPUT: type_conformance Bar:IBar=0

[shader("compute")]
[numthreads(1, 1, 1)]
void computeMain()
{
    outputBuffer[0] = inBuffer[0].first() + inBuffer[0].X;
}

// CHECK:      type: int32_t
// CHECK-NEXT: {{^}}15{{$}}
