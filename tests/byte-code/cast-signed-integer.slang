//TEST:INTERPRET(filecheck=BC): -disasm
//TEST:INTERPRET(filecheck=CHECK):

// Casts whose source or destination is a signed integer type must convert as signed values in the
// bytecode VM: a negative floating-point value truncates to a negative integer, a negative integer
// converts to a negative floating-point value, and a narrow signed integer sign-extends when it is
// widened. Each cast lives in its own function so that it runs as a VM `cast` instruction instead
// of being folded at compile time.

// BC-DAG: cast.i32.f32
// BC-DAG: cast.i32.f64
// BC-DAG: cast.i64.f32
// BC-DAG: cast.i8.f32
// BC-DAG: cast.i32v2.f32v2
// BC-DAG: cast.f32.i32
// BC-DAG: cast.f64.i64
// BC-DAG: cast.i32.i8
// BC-DAG: cast.i32.i16
// BC-DAG: cast.i64.i32
// BC-DAG: cast.u64.i32
// BC-DAG: cast.i8.i32

int floatToInt(float x) { return (int)x; }
int doubleToInt(double x) { return (int)x; }
int64_t floatToInt64(float x) { return (int64_t)x; }
int8_t floatToInt8(float x) { return (int8_t)x; }
int2 float2ToInt2(float2 x) { return int2(x); }
float intToFloat(int x) { return (float)x; }
double int64ToDouble(int64_t x) { return (double)x; }
int int8ToInt(int8_t x) { return (int)x; }
int int16ToInt(int16_t x) { return (int)x; }
int64_t intToInt64(int x) { return (int64_t)x; }
uint64_t intToUInt64(int x) { return (uint64_t)x; }
int8_t intToInt8(int x) { return (int8_t)x; }

void main()
{
    // CHECK: -9 -2 -7
    printf("%d %d %d\n", floatToInt(-9.0), floatToInt(-2.5), doubleToInt(-7.0));
    // CHECK: -3
    printf("%lld\n", floatToInt64(-3.0));
    // CHECK: -5
    printf("%d\n", (int)floatToInt8(-5.0));
    let v = float2ToInt2(float2(-1.5, -2.5));
    // CHECK: -1 -2
    printf("%d %d\n", v.x, v.y);
    // CHECK: -3.0 -5.0
    printf("%.1f %.1lf\n", intToFloat(-3), int64ToDouble(-5));
    // CHECK: -1 -2
    printf("%d %d\n", int8ToInt(int8_t(-1)), int16ToInt(int16_t(-2)));
    // CHECK: -1
    printf("%lld\n", intToInt64(-1));
    // CHECK: ffffffffffffffff
    printf("%llx\n", intToUInt64(-1));
    // CHECK: -128
    printf("%d\n", (int)intToInt8(384));
}
