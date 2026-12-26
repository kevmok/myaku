cbuffer ObjectIdFragUniform : register(b0, space3) { uint4 object_id; };

uint fs_main() : SV_Target0 {
    return object_id.x;
}
