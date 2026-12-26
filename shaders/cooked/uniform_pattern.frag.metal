#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct Pattern
{
    float4 lane0;
    float4 lane1;
    float4 lane2;
    float4 lane3;
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

fragment fs_main_out fs_main(constant Pattern& _29 [[buffer(0)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float4 _102;
    do
    {
        if (gl_FragCoord.y < 4.0)
        {
            _102 = select(_29.lane1, _29.lane0, bool4(gl_FragCoord.x < 4.0));
            break;
        }
        _102 = select(_29.lane3, _29.lane2, bool4(gl_FragCoord.x < 4.0));
        break;
    } while(false);
    out._entryPointOutput = _102;
    return out;
}
