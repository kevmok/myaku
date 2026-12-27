#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct JfaPassUniform
{
    float4 size_inv;
    float4 step_mode;
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

fragment fs_main_out fs_main(constant JfaPassUniform& _147 [[buffer(0)]], texture2d<float> source [[texture(0)]], texture2d<float> emissive [[texture(1)]], sampler source_samp [[sampler(0)]], sampler emissive_samp [[sampler(1)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float4 _733;
    do
    {
        int2 _404 = int2(gl_FragCoord.xy);
        float2 _406 = float2(_404);
        float4 _381 = source.sample(source_samp, ((float2(_404) + float2(0.5)) * _147.size_inv.zw), level(0.0));
        if (_147.step_mode.w < 0.5)
        {
            _733 = select(float4(-1.0, -1.0, _406), float4(_406, -1.0, -1.0), bool4((_147.step_mode.x > 0.0) ? (_381.w >= _147.step_mode.x) : ((_381.w > 0.0) || any(emissive.sample(emissive_samp, ((float2(_404) + float2(0.5)) * _147.size_inv.zw), level(0.0)).xyz > float3(0.0)))));
            break;
        }
        if (_147.step_mode.w < 1.5)
        {
            int2 _470 = int2(_147.size_inv.xy);
            int _473 = int(_147.step_mode.x);
            for (int _723 = -1; _723 <= 1; _723++)
            {
                for (int _724 = -1; _724 <= 1; _724++)
                {
                    int2 _491 = _404 + (int2(_724, _723) * int2(_473));
                    if (any(_491 < int2(0)) || any(_491 >= _470))
                    {
                        continue;
                    }
                    float4 _513 = source.sample(source_samp, ((float2(_491) + float2(0.5)) * _147.size_inv.zw), level(0.0));
                    float2 _515 = _513.xy;
                    float2 _389 = _515;
                    float2 _390 = _381.xy;
                    bool _726;
                    do
                    {
                        if (_389.x < 0.0)
                        {
                            _726 = false;
                            break;
                        }
                        if (_390.x < 0.0)
                        {
                            _726 = true;
                            break;
                        }
                        float _600 = dot(_515 - _406, _515 - _406);
                        float _607 = dot(_381.xy - _406, _381.xy - _406);
                        if (_600 != _607)
                        {
                            _726 = _600 < _607;
                            break;
                        }
                        _726 = (_389.y != _390.y) ? (_389.y < _390.y) : (_389.x < _390.x);
                        break;
                    } while(false);
                    if (_726)
                    {
                        _381.x = _513.x;
                        _381.y = _513.y;
                    }
                    float2 _529 = _513.zw;
                    float2 _392 = _529;
                    float2 _393 = _381.zw;
                    bool _727;
                    do
                    {
                        if (_392.x < 0.0)
                        {
                            _727 = false;
                            break;
                        }
                        if (_393.x < 0.0)
                        {
                            _727 = true;
                            break;
                        }
                        float _657 = dot(_529 - _406, _529 - _406);
                        float _664 = dot(_381.zw - _406, _381.zw - _406);
                        if (_657 != _664)
                        {
                            _727 = _657 < _664;
                            break;
                        }
                        _727 = (_392.y != _393.y) ? (_392.y < _393.y) : (_392.x < _393.x);
                        break;
                    } while(false);
                    if (_727)
                    {
                        _381.z = _513.z;
                        _381.w = _513.w;
                    }
                }
            }
            _733 = _381;
            break;
        }
        bool _556 = all(_381.xy == _406);
        float4 _568 = float4(0.0, select(_381.xy, _381.zw, bool2(_556)), float(_556));
        float4 _396 = _568;
        float4 _397 = _568;
        float _722;
        do
        {
            if (_397.y < 0.0)
            {
                _722 = (_397.w > 0.5) ? (-1000000.0) : 1000000.0;
                break;
            }
            float _711 = length(_568.yz - float2(_404));
            _722 = (_397.w > 0.5) ? (0.5 - _711) : (_711 - 0.5);
            break;
        } while(false);
        _396.x = fast::clamp(_722, -65504.0, 65504.0);
        _733 = _396;
        break;
    } while(false);
    out._entryPointOutput = _733;
    return out;
}
