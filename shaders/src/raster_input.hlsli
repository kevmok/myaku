#ifndef MYAKU_RASTER_INPUT
#define MYAKU_RASTER_INPUT
// Our vertex shaders write SV_Position to register 0. D3D12 links the
// following varyings by register, even when the pixel shader ignores position.
// Leave the location-based SPIR-V and Metal inputs unchanged.
#if defined(__hlsl_dx_compiler) && !defined(__spirv__)
#define MYAKU_RASTER_POSITION float4 raster_position : SV_Position,
#define MYAKU_RASTER_INPUTS(varying, position) position, varying
#else
#define MYAKU_RASTER_POSITION
#define MYAKU_RASTER_INPUTS(varying, position) varying, position
#endif
#endif
