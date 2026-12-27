# Third-party notices

## SGL for Blood font package

Myaku vendors the [SGL for Blood `pkg/font` package](https://github.com/stevepryde/sgl-blood/tree/6e550c187c77e7edfb10a4738b22f8d9ae9a7f3c/pkg/font)
from commit `6e550c187c77e7edfb10a4738b22f8d9ae9a7f3c` of
[stevepryde/sgl-blood](https://github.com/stevepryde/sgl-blood).
Copyright (c) 2026 Stephen Pryde. Licensed under MIT OR Apache-2.0.
The license texts are in [LICENSE-MIT](pkg/font/LICENSE-MIT) and
[LICENSE-APACHE](pkg/font/LICENSE-APACHE).

The upstream sources, tests, and README are included verbatim. Myaku adds
[`atlas.blood`](pkg/font/atlas.blood) for R8 atlas packing and text layout
and [`atlas_tests.blood`](pkg/font/atlas_tests.blood) for atlas tests.

## SGL for Blood physics query tests

Tests whose names start with `sgl:` in
[`queries_tests.blood`](pkg/phys2/queries_tests.blood) adapt spatial query edge
cases from `pkg/physics/query_tests.blood`, `pkg/physics/convex_tests.blood`, and
`pkg/physics/world_tests.blood` in the
[SGL for Blood `pkg/physics` package](https://github.com/stevepryde/sgl-blood/tree/6e550c187c77e7edfb10a4738b22f8d9ae9a7f3c/pkg/physics)
at commit `6e550c187c77e7edfb10a4738b22f8d9ae9a7f3c`.
Copyright (c) 2026 Stephen Pryde. Licensed under MIT OR Apache-2.0, the same
terms as the font package above; the license texts are in
[LICENSE-MIT](pkg/font/LICENSE-MIT) and [LICENSE-APACHE](pkg/font/LICENSE-APACHE).

The tests are rewritten for `phys2`'s world and entity IDs. Myaku does not
include or depend on SGL's physics implementation.

## SGL for Blood glTF package

Myaku vendors the [SGL for Blood `pkg/gltf` package](https://github.com/stevepryde/sgl-blood/tree/6e550c187c77e7edfb10a4738b22f8d9ae9a7f3c/pkg/gltf)
from commit `6e550c187c77e7edfb10a4738b22f8d9ae9a7f3c` (introduced in `44e41ac`)
of [stevepryde/sgl-blood](https://github.com/stevepryde/sgl-blood).
Copyright (c) 2026 Stephen Pryde. Licensed under MIT OR Apache-2.0.
The license texts are in [LICENSE-MIT](pkg/gltf/LICENSE-MIT) and
[LICENSE-APACHE](pkg/gltf/LICENSE-APACHE).

Slice 9 extends the vendored loader with `KHR_materials_clearcoat`, `KHR_materials_ior`,
and `KHR_materials_transmission`. [Provenance](pkg/gltf/PROVENANCE.md) lists the
changes and tests.

## SGL for Blood mikktspace package

Myaku vendors the [SGL for Blood `pkg/mikktspace` package](https://github.com/stevepryde/sgl-blood/tree/6e550c187c77e7edfb10a4738b22f8d9ae9a7f3c/pkg/mikktspace)
from commit `6e550c187c77e7edfb10a4738b22f8d9ae9a7f3c` (introduced in `0bbb6d1`)
of [stevepryde/sgl-blood](https://github.com/stevepryde/sgl-blood).
Copyright (c) 2026 Stephen Pryde. Licensed under `Zlib AND (MIT OR Apache-2.0)`.
The MIT and Apache-2.0 license texts are in [LICENSE-MIT](pkg/mikktspace/LICENSE-MIT)
and [LICENSE-APACHE](pkg/mikktspace/LICENSE-APACHE).

The upstream sources, tests, README, and `package.blood` are included verbatim.
[`tools/cook_bloodshot_glb/mikktspace_local.blood`](tools/cook_bloodshot_glb/mikktspace_local.blood)
is an altered offline adaptation of `pkg/mikktspace` (changed types, names, and
fixed 180-degree threshold API) used strictly by the offline GLB post-cooker,
with zero runtime dependency in engine packages or `apps/player`.
`pkg/mikktspace` is an altered Blood adaptation of MikkTSpace via
`bevy_mikktspace` 1.0.0 (`Zlib AND (MIT OR Apache-2.0)`). The upstream
third-party notices are reproduced verbatim below:

```text
Copyright (C) 2011 by Morten S. Mikkelsen

This software is provided 'as-is', without any express or implied
warranty.  In no event will the authors be held liable for any damages
arising from the use of this software.

Permission is granted to anyone to use this software for any purpose,
including commercial applications, and to alter it and redistribute it
freely, subject to the following restrictions:

1. The origin of this software must not be misrepresented; you must not
   claim that you wrote the original software. If you use this software
   in a product, an acknowledgment in the product documentation would be
   appreciated but is not required.
2. Altered source versions must be plainly marked as such, and must not be
   misrepresented as being the original software.
3. This notice may not be removed or altered from any source distribution.

MIT License

Copyright (c) 2017 The mikktspace Library Developers

Permission is hereby granted, free of charge, to any
person obtaining a copy of this software and associated
documentation files (the "Software"), to deal in the
Software without restriction, including without
limitation the rights to use, copy, modify, merge,
publish, distribute, sublicense, and/or sell copies of
the Software, and to permit persons to whom the Software
is furnished to do so, subject to the following
conditions:

The above copyright notice and this permission notice
shall be included in all copies or substantial portions
of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF
ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED
TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A
PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT
SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY
CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION
OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR
IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER
DEALINGS IN THE SOFTWARE.
```

## Bloodshot temporal verification

[`temporal.blood`](pkg/observe/temporal.blood) adapts the temporal verification
math from [Bloodshot](https://github.com/anomalyco/bloodshot) at commit
`d3585dc2473cb2bb86b89c405bec1aa82001fc01`:

- `src/verify/temporal.blood` (blob `2025620204885afd16b1621c7a677e5a23ac1e4b`)
- `src/verify/temporal_track.blood` (blob `c08830e922d14996b967793f7addb2f9a237ee60`)
- `src/verify/rules.blood` (blob `8e092b9dc385b7d7760a5462a167669163d47ad5`)

Copyright (c) 2026 Anomaly. Licensed under the MIT License.

The checks (pop-in, pop-out, fade cuts, teleports, jumps, velocity snaps, and
oscillation) are rewritten for Myaku's world-space `TrackedSample`s with cut
windows and evidence levels; they no longer read `ui.Rect` element tracks.
Myaku adds the planted-foot slip rule over `myaku_motion.MotionLedger`. Myaku
does not include or depend on Bloodshot at runtime.

```text
MIT License

Copyright (c) 2026 Anomaly

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

## Bloodshot procedural asset factory attribution

The offline procedural asset factory under [`recipes/bloodshot/`](recipes/bloodshot/)
and the GLB post-cooker under [`tools/cook_bloodshot_glb/`](tools/cook_bloodshot_glb/)
follow procedural recipe conventions inspired by
[Bloodshot](https://github.com/anomalyco/bloodshot) at commit
`d3585dc2473cb2bb86b89c405bec1aa82001fc01`.
Copyright (c) 2026 Anomaly. Licensed under the MIT License (full license text
reproduced in the Bloodshot temporal verification section above).

All recipes in `recipes/bloodshot/` and cooked assets in `assets/outdoor/` are
generated strictly offline by self-contained pure-Blood programs. Myaku does
NOT include, link, or depend on Bloodshot or Baku at runtime in engine packages
or `apps/player` (`AGENTS.md` Invariant #7).

### Slice 10 offline showcase assets

[The Bloodshot showcase cook](recipes/bloodshot/cook_showcase.sh) generates
skies, material maps and rocks under [assets/showcase/bloodshot/](assets/showcase/bloodshot/).
The [showcase manifest](recipes/bloodshot/showcase_manifest.json) records the
recipe arguments, output paths and SHA-256 digests.

The Baku geometry scripts [cook_cyberpunk.sh](recipes/baku/cook_cyberpunk.sh),
[cook_dungeon.sh](recipes/baku/cook_dungeon.sh),
[cook_showcase_packs.sh](recipes/baku/cook_showcase_packs.sh) and
[cook_outdoor_v2.sh](recipes/baku/cook_outdoor_v2.sh) produce GLBs under
[assets/showcase/](assets/showcase/). All generation runs strictly offline.
The engine packages and `apps/player` have zero runtime dependencies on
Bloodshot or Baku (Invariant 7 in `AGENTS.md`).

## JetBrains Mono Regular

[`JetBrainsMono-Regular.ttf`](assets/fonts/JetBrainsMono-Regular.ttf) is the
unmodified static TrueType font at `fonts/ttf/JetBrainsMono-Regular.ttf` in
[JetBrainsMono-2.304.zip](https://github.com/JetBrains/JetBrainsMono/releases/download/v2.304/JetBrainsMono-2.304.zip)
from the [official v2.304 release](https://github.com/JetBrains/JetBrainsMono/releases/tag/v2.304).
Copyright 2020 The JetBrains Mono Project Authors. Licensed under the SIL
Open Font License, Version 1.1. The release license is in [OFL.txt](assets/fonts/OFL.txt).
