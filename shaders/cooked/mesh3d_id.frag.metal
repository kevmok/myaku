#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct ObjectIdFragUniform
{
    uint4 object_id;
};

struct fs_main_out
{
    uint _entryPointOutput [[color(0)]];
};

fragment fs_main_out fs_main(constant ObjectIdFragUniform& _13 [[buffer(0)]])
{
    fs_main_out out = {};
    out._entryPointOutput = _13.object_id.x;
    return out;
}
