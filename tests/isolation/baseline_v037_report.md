# Shipping isolation at v0.3.7

Base `51b352e52bce0be10c592071f752d887d74ce000`, Blood 0.0.26, macOS arm64.
The read-only `--baseline-report` command exits 1. Its complete sorted stdout follows.

```text
[Structural] forbidden-edge apps/player -> author
[Structural] forbidden-edge apps/player -> kits -> author
[Structural] forbidden-edge apps/player -> kitview -> kits -> author
[Structural] forbidden-edge apps/player -> procgen -> author
[Structural] forbidden-edge host_pkg -> author
[Structural] forbidden-edge host_pkg -> kits -> author
[Structural] forbidden-edge host_pkg -> kitview -> kits -> author
[Structural] forbidden-edge host_pkg -> procgen -> author
[Structural] forbidden-edge host_pkg -> project_pkg (KIT_PACKAGE) -> author
[Structural] forbidden-edge host_pkg -> project_pkg (KIT_PACKAGE) -> kits -> author
[Structural] missing-package content pkg/content []
[Structural] missing-source pkg/content/package.blood
[Structural] unallowlisted-source pkg/gameui/inspector.blood
[Structural] unallowlisted-source pkg/gameui/inspector3d.blood
[Structural] unallowlisted-source pkg/gameui/net_inspector.blood
[Structural] unallowlisted-source pkg/gameui/studio_bench.blood
[Structural] unallowlisted-staged-package pkg/draw/metal_tests
[Structural] unallowlisted-staged-package pkg/motion/physical
[Structural] unallowlisted-staged-package pkg/platform/durable
```

## Structural evidence

The four declarations to migrate are in `apps/player/package.blood`, `pkg/kits/package.blood`, `pkg/procgen/package.blood` and `KIT_PACKAGE` in `apps/lab/kit_starter.blood`. Rewriting the first manifest creates the host. Rewriting the last creates the project. The baseline models those rewrites from the checkout. The generated audit independently found all six host paths in a staged toy2d workspace with `game_custom_game` in place of `project_pkg (KIT_PACKAGE)`.

Blood resolved 46 generic packages and 47 generated packages, including 12 locked packages in each. Both roots have the positive path `player -> gameui -> ui.authority`. The four UI source files affect both roots. The three nested packages enter the generated source tree via recursive directory copies. They are outside its resolved graph. In particular, `platform.durable` declares additional FFI and `draw_metal` depends on tooling. Exclude the three subtrees from staging.

## Observed evidence from separate artifact checks

Release builds in disposable directories retained 219 `_blood$author_` symbols in the generic twin and 115 in the toy2d twin. Both shipping executables and both twins contained author strings. Both twins defined `player.main`. The generic twin also defined `ui.authority.Registry.new` and the generated twin defined `game_custom_game.load_project_game`. The generated twin had no UI leaf symbols.

The unmodified link in both twins was `/opt/homebrew/opt/sdl3/lib/libSDL3.0.dylib`. The release script rewrites only the shipping executable. Apply the same install-name change to the audit twins before strict verification. The stock 19-entry MPAK and the generated 7-entry MPAK matched their respective independent path lists. These are artifact observations, separate from the read-only structural command.
