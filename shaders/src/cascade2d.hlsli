// light2d.RadianceCascadeUniform. Coordinates are rebased so every probe index is small.
cbuffer RadianceCascadeUniform : register(b0, space3) {
    float4 probe;
    float4 interval;
    float4 upper;
    float4 grid_origin;
    float4 window_origin;
    float4 window;
    float4 sky_bounce;
};

// Cascade i keeps each probe's rays in a tile 2^i texels high, row by row.
int2 tile_size(float dirs, int level) {
    int height = 1 << level;
    return int2(int(dirs) / height, height);
}

int2 ray_texel(int2 cell, int j, int2 tile) {
    return cell * tile + int2(j % tile.x, j / tile.x);
}
