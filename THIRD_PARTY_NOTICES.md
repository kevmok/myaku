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

## JetBrains Mono Regular

[`JetBrainsMono-Regular.ttf`](assets/fonts/JetBrainsMono-Regular.ttf) is the
unmodified static TrueType font at `fonts/ttf/JetBrainsMono-Regular.ttf` in
[JetBrainsMono-2.304.zip](https://github.com/JetBrains/JetBrainsMono/releases/download/v2.304/JetBrainsMono-2.304.zip)
from the [official v2.304 release](https://github.com/JetBrains/JetBrainsMono/releases/tag/v2.304).
Copyright 2020 The JetBrains Mono Project Authors. Licensed under the SIL
Open Font License, Version 1.1. The release license is in [OFL.txt](assets/fonts/OFL.txt).
