#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct MorphUniform
{
    float4 axis;
    float4 pixel;
    float4x4 inverse_projection;
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 uv [[user(locn0)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant MorphUniform& _135 [[buffer(0)]], texture2d<float> image [[texture(0)]], texture2d<float> depths [[texture(1)]], sampler image_sampler [[sampler(0)]], sampler nearest_sampler [[sampler(1)]])
{
    fs_main_out out = {};
    float3 _773 = image.sample(image_sampler, in.uv, level(0.0)).xyz;
    float3 _1275;
    if (_135.axis.z > 0.0)
    {
        float _779 = dot(image.sample(image_sampler, in.uv, level(0.0)).xyz, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875));
        float2 _1262;
        if (abs(dot(image.sample(image_sampler, (in.uv - _135.axis.xy), level(0.0)).xyz, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)) - _779) > abs(dot(image.sample(image_sampler, (in.uv + _135.axis.xy), level(0.0)).xyz, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)) - _779))
        {
            _1262 = -_135.axis.xy;
        }
        else
        {
            _1262 = _135.axis.xy;
        }
        float _664 = dot(image.sample(image_sampler, (in.uv + _1262), level(0.0)).xyz, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)) - _779;
        float3 _1276;
        if (abs(_664) > 0.0500000007450580596923828125)
        {
            float2 _679 = select(float2(0.0, _135.pixel.y), float2(_135.pixel.x, 0.0), bool2(_135.axis.x == 0.0));
            float2 _618 = float2(0.0);
            for (int _1263 = 0; _1263 < 2; _1263++)
            {
                for (int _1294 = 1; _1294 <= 6; _1294++)
                {
                    float2 _700 = in.uv + ((_679 * float((_1263 * 2) - 1)) * float(_1294));
                    if (((dot(image.sample(image_sampler, (_700 + _1262), level(0.0)).xyz, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)) - dot(image.sample(image_sampler, _700, level(0.0)).xyz, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875))) / _664) < 0.5)
                    {
                        break;
                    }
                    _618[_1263] += 1.0;
                }
            }
            _1276 = mix(_773, image.sample(image_sampler, (in.uv + _1262), level(0.0)).xyz, float3((0.4199999868869781494140625 * (1.0 - (fast::min(_618.x, _618.y) * 0.16666667163372039794921875))) / (1.0 + fast::min(_618.x, _618.y))));
        }
        else
        {
            _1276 = _773;
        }
        _1275 = _1276;
    }
    else
    {
        _1275 = _773;
    }
    float3 _1277;
    if (_135.axis.w > 0.0)
    {
        float _1272;
        do
        {
            int _1268;
            float4 _1269;
            float4 _1270;
            float _1271;
            _1271 = 1.0;
            _1270 = float4(0.0);
            _1269 = float4(0.0);
            _1268 = 0;
            int _1282;
            float4 _1289;
            float4 _1292;
            float _1301;
            for (int _1267 = -1; _1267 <= 1; _1271 = _1301, _1270 = _1292, _1269 = _1289, _1268 = _1282, _1267++)
            {
                _1292 = _1270;
                _1289 = _1269;
                _1282 = _1268;
                _1301 = _1271;
                float _1302;
                int _1310;
                float4 _1312;
                float4 _1313;
                for (int _1278 = -1; _1278 <= 1; _1292 = _1313, _1289 = _1312, _1282 = _1310, _1278++, _1301 = _1302)
                {
                    bool _1105;
                    float4 _1280;
                    do
                    {
                        float2 _1022 = fast::clamp(in.uv + (float2(float(_1278), float(_1267)) * _135.pixel.xy), _135.pixel.xy * 0.5, float2(1.0) - (_135.pixel.xy * 0.5));
                        float4 _1027 = depths.sample(nearest_sampler, _1022, level(0.0));
                        float _1028 = _1027.x;
                        _1105 = (_135.pixel.w > 0.5) ? (_1028 == 1.0) : (_1028 == 0.0);
                        if (_1105)
                        {
                            _1280 = float4(0.0);
                            break;
                        }
                        float2 _999 = _135.pixel.xy * sign((float2(1.0) - _135.pixel.xy) - _1022);
                        float4 _1118 = _135.inverse_projection * float4((_1022 * float2(2.0, -2.0)) + float2(-1.0, 1.0), _1028, 1.0);
                        float4 _1106 = _1118;
                        float3 _1124 = _1118.xyz / float3(_1106.w);
                        float3 _1000 = _1124;
                        float2 _1058 = _1022 + float2(_999.x, 0.0);
                        float4 _1141 = depths.sample(nearest_sampler, _1058, level(0.0));
                        float _1142 = _1141.x;
                        float4 _1173 = _135.inverse_projection * float4((_1058 * float2(2.0, -2.0)) + float2(-1.0, 1.0), ((_135.pixel.w > 0.5) ? (_1142 == 1.0) : (_1142 == 0.0)) ? _1028 : _1142, 1.0);
                        float4 _1161 = _1173;
                        float2 _1067 = _1022 + float2(0.0, _999.y);
                        float4 _1196 = depths.sample(nearest_sampler, _1067, level(0.0));
                        float _1197 = _1196.x;
                        float4 _1228 = _135.inverse_projection * float4((_1067 * float2(2.0, -2.0)) + float2(-1.0, 1.0), ((_135.pixel.w > 0.5) ? (_1197 == 1.0) : (_1197 == 0.0)) ? _1028 : _1197, 1.0);
                        float4 _1216 = _1228;
                        float3 _1079 = cross((_1173.xyz / float3(_1161.w)) - _1124, (_1228.xyz / float3(_1216.w)) - _1124) * sign(_999.x * _999.y);
                        _1280 = float4(_1079 * rsqrt(fast::max(dot(_1079, _1079), 1.0000000458137049657431332655433e-18)), log2(fast::max(-_1000.z, 9.9999997473787516355514526367188e-06)));
                        break;
                    } while(false);
                    float4 _874 = _1280;
                    if (_1105)
                    {
                        _1313 = _1292;
                        _1312 = _1289;
                        _1310 = _1282;
                        _1302 = _1301;
                        continue;
                    }
                    float _1304;
                    if ((_1278 == 0) && (_1267 == 0))
                    {
                        float4 _1249 = float4((in.uv * float2(2.0, -2.0)) + float2(-1.0, 1.0), 0.0, 1.0);
                        _1304 = (_135.pixel.w > 0.5) ? abs(_874.z) : abs(dot(_1280.xyz, fast::normalize((_135.inverse_projection * float4(_1249.x, _1249.y, _1249.z, _1249.w)).xyz)));
                    }
                    else
                    {
                        _1304 = _1301;
                    }
                    _1313 = _1292 + ((_1280 * float(_1267)) * float(2 - abs(_1278)));
                    _1312 = _1289 + ((_1280 * float(_1278)) * float(2 - abs(_1267)));
                    _1310 = _1282 + 1;
                    _1302 = _1304;
                }
            }
            if (_1268 != 9)
            {
                _1272 = (_1268 == 0) ? 0.0 : 1.0;
                break;
            }
            float4 _980 = sqrt((_1269 * _1269) + (_1270 * _1270));
            float4 _881 = _980;
            _1272 = fast::max(smoothstep(0.3499999940395355224609375, 1.10000002384185791015625, _881.w * fast::max(0.039999999105930328369140625, _1271)), smoothstep(2.0, 4.0, length(_980.xyz)));
            break;
        } while(false);
        _1277 = _1275 * (1.0 - (0.85000002384185791015625 * _1272));
    }
    else
    {
        _1277 = _1275;
    }
    out._entryPointOutput = float4(_1277, 1.0);
    return out;
}
