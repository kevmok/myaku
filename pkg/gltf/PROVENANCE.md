# Provenance

Vendored from [`stevepryde/sgl-blood`](https://github.com/stevepryde/sgl-blood)
at pinned commit `6e550c187c77e7edfb10a4738b22f8d9ae9a7f3c`.

- Upstream path: `pkg/gltf/`
- Introduced in upstream commit: `44e41ac` ("Add standalone glTF 2.0 and GLB loader package (pkg/gltf)")
- Last upstream touch at pin: `1d5adbd`
- License: `MIT OR Apache-2.0` (`LICENSE-MIT`, `LICENSE-APACHE`)

## Modifications

Files not listed here are the upstream versions, unchanged.

Slice 9 adds three ratified glTF 2.0 material extensions, under the same `MIT OR Apache-2.0` terms:

| Extension | `Material` fields | Accepted range |
|---|---|---|
| `KHR_materials_clearcoat` | `clearcoat_factor`, `clearcoat_roughness_factor`, `clearcoat_texture`, `clearcoat_roughness_texture`, `clearcoat_normal_texture` | factors in `0..=1` |
| `KHR_materials_ior` | `ior` (default 1.5) | `0`, or `>= 1` |
| `KHR_materials_transmission` | `transmission_factor`, `transmission_texture` | factor in `0..=1` |

- `model.blood`: the fields above, all defaulted, so upstream struct literals still compile.
- `material.blood`: parses the extensions; the upstream normal-texture parsing moved into a helper shared with `clearcoatNormalTexture`.
- `validate.blood`: rejects out-of-range texture indices in the new slots.
- `ext_pbr_tests.blood`: new tests written for Myaku.
