// An array of matrices with an explicit `row_major` / `column_major` layout converts to an array
// of the same matrix type with another layout, element by element, as a single matrix does.
// Each case passes or assigns such an array where a differently laid out array is expected.

//TEST:COMPARE_COMPUTE(filecheck-buffer=CHECK):-cpu -output-using-type
//TEST:COMPARE_COMPUTE(filecheck-buffer=CHECK):-cpu -output-using-type -xslang -matrix-layout-column-major
//TEST(compute, vulkan):COMPARE_COMPUTE(filecheck-buffer=CHECK):-vk -output-using-type
//TEST(compute, vulkan):COMPARE_COMPUTE(filecheck-buffer=CHECK):-vk -output-using-type -xslang -matrix-layout-column-major

//TEST_INPUT:ubuffer(data=[0 0 0 0 0 0 0 0 0 0 0], stride=4):out,name=outputBuffer
RWStructuredBuffer<float> outputBuffer;

struct Matrices
{
    row_major float2x3 rows[2];
    column_major float2x3 columns[2];
    row_major float2x3 nested[2][2];
}

// Reads two elements that a transposed or reordered copy would move.
float probe(float2x3 values[2])
{
    return values[1][0][2] * 100 + values[0][1][0];
}

func probeRowMajor(values : row_major float2x3[2]) -> float
{
    return values[1][0][2] * 100 + values[0][1][0];
}

float probeUnsized(float2x3 values[])
{
    return values.getCount() * 1000 + values[1][0][2] * 100 + values[0][1][0];
}

// The element count is known only once the function is specialized.
func probeGeneric<let N : int>(values : row_major float2x3[N]) -> float
{
    float2x3 local[N] = values;
    return local[N - 1][0][2] * 100 + local[0][1][0];
}

[numthreads(1, 1, 1)]
void computeMain()
{
    Matrices m;
    for (int i = 0; i < 2; ++i)
    {
        for (int r = 0; r < 2; ++r)
        {
            for (int c = 0; c < 3; ++c)
            {
                float value = i * 6 + r * 3 + c;
                m.rows[i][r][c] = value;
                m.columns[i][r][c] = 20 + value;
                m.nested[0][i][r][c] = 40 + value;
                m.nested[1][i][r][c] = 60 + value;
            }
        }
    }

    // CHECK: 803
    outputBuffer[0] = probe(m.rows);
    // CHECK: 2823
    outputBuffer[1] = probe(m.columns);

    float2x3 local[2] = m.rows;
    // CHECK: 803
    outputBuffer[2] = probe(local);

    local = m.columns;
    // CHECK: 2823
    outputBuffer[3] = probe(local);

    float2x3 nested[2][2] = m.nested;
    // CHECK: 6863
    outputBuffer[4] = probe(nested[1]);

    column_major float2x3 columnLocal[2] = m.rows;
    // CHECK: 803
    outputBuffer[5] = probe(columnLocal);

    // CHECK: 2823
    outputBuffer[6] = probeRowMajor(local);
    // CHECK: 2823
    outputBuffer[7] = probeRowMajor(m.columns);

    // CHECK: 803
    outputBuffer[8] = probeGeneric(m.rows);
    // CHECK: 2823
    outputBuffer[9] = probeGeneric<2>(m.columns);

    // CHECK: 2803
    outputBuffer[10] = probeUnsized(m.rows);
}
