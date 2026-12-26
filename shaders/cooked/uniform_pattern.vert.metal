#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct vs_main_out
{
    float4 gl_Position [[position]];
};

vertex vs_main_out vs_main(uint gl_VertexIndex [[vertex_id]])
{
    vs_main_out out = {};
    out.gl_Position = float4((float2(float((gl_VertexIndex << uint(1)) & 2u), float(gl_VertexIndex & 2u)) * 2.0) - float2(1.0), 0.0, 1.0);
    return out;
}
