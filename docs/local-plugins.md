# Local scene mods

The [bounce plugin](../plugins/bounce/plugin.json) changes the drop height and
restitution of the felt ball in the [3D sandbox](../scenes/sandbox3d.json).
Its second preset changes gravity. Both use the engine's scene patch operation.
Studio and Code Mode edit the same live scene. The player can run the result
as ordinary scene JSON.

For a 2D example, the [Lantern challenge](../examples/lantern-challenge/README.md)
moves the pickup and embers in a generated `topdown2d` project.

## Give a game its first mod

With the CLI, player and Studio installed together, start in a new directory.

```sh
myaku new lantern --template topdown2d
cd lantern
myaku plugins new torch scenes/main.json lantern
cat plugins/torch/plugin.json
myaku plugins list
```

The generator reads the lantern's authored X position, −6.4375 m. It writes
one manifest with a slider, a bounded numeric argument and the operation
`myaku.ext.torch.place`. The initial default restores that position. Try
changing `extensions[0].schema.properties.x.default` to `-6.125` to move the
pickup five logical pixels to the right. Review the file, then run

```sh
myaku plugins lock torch
myaku studio --plugins
```

Pause, drag **Position X (m)**, then choose **Revert** in the edit feed.
An agent attached to this session can also call
`myaku.ext.torch.place({x = -6.125})`. Close Studio and try the preset from
the manifest in the shipping player.

```sh
myaku plugins bake myaku.ext.torch.place scenes/main.json scenes/alternate.json
myaku play --scene scenes/alternate.json
myaku play --scene scenes/alternate.json --headless
```

These commands leave `game.json` and the entry scene intact. An edited
level can change which route wins. Use `--scenario` with a new input tape
to check that route. `plugins new` refuses unknown targets, links and
existing manifests. The command leaves the lock and running sessions alone.

## Try it in Studio

Run these commands in the project root. With Blood 0.0.30 and SDL3 installed,
build the executables in the same directory so `myaku studio` can find its sibling.

```sh
bin=$(mktemp -d)
blood build --dev apps/lab -o "$bin/myaku"
blood build --dev apps/studio -o "$bin/myaku-studio"
blood build --dev apps/player -o "$bin/myaku-player"
export PATH="$bin:$PATH"

myaku plugins list
cat plugins/bounce/plugin.json
myaku plugins lock bounce
myaku studio scenes/sandbox3d.json --plugins
```

Pause the scene and drag **Drop height (m)** in the left dock's **Felt ball**
from 2.5 to 5. Release it to commit a single edit, then resume to watch the
fall. Try a higher **Restitution** to see a stronger rebound. The sliders show
the authored values, so the height stays at 5 as the ball moves.

The drawer's **Structural** label refers to its authored inputs. The feed
identifies who edited the scene and which operation ran. Use **Before** to
compare, return to **Live**, and choose **Revert** on the latest edit. The
drawer hides during comparisons, in the model workbench and when its target
is absent. A control captures
the plugin generation and scene revision. If an agent changes the scene
during your drag, release the pointer and try again on the current control.

## Call it from Code Mode

Connect an MCP client to Studio's loopback endpoint to share the window and
feed. For a separate session, use the command below as the client's stdio server.

```sh
myaku mcp --stdio --plugins --scene scenes/sandbox3d.json
```

`--plugins` also works with `myaku mcp --http` and `myaku dev --mcp-http`.
The server still exposes exactly three tools. Send these arguments to each
one in turn.

| Tool | Arguments |
| --- | --- |
| `search` | `{"query":"bounce","namespace":"ext"}` |
| `describe` | `{"paths":["myaku.ext.bounce.*"]}` |
| `execute` | `{"code":"myaku.ext.bounce.launch() myaku.sim.step(3) return myaku.scene.inspect('ball_felt_1').position.y"}` |

The last call drops the ball from 5 m with restitution 0.98. After three
ticks the reported height should be just under 5. The default dry run restores
the original state and revision. Inspect `rollback_verified` and `revision`
in the response. To commit an edit, send this to `execute`.

```json
{
  "code": "return myaku.ext.bounce.launch({ y = 4 })",
  "dry_run": false,
  "commit": true
}
```

An empty argument list applies every default. Pass one nonempty table to
change only the listed fields. The call above keeps the current restitution.
For concurrent edits, include the last observed `base_revision` with the
request. A successful call returns the usual scene patch receipt.

Try the following Lua in one `execute` request with the same commit flags.

```lua
myaku.ext.bounce.launch({ y = 7 })
myaku.ext.bounce.moon({ gravity_y = 1000 })
```

The second value exceeds its declared range. The entire script rolls back,
including the change to 7 m. Unhandled Lua errors and instruction limit failures also
roll back. Call `myaku.ext.bounce.moon()` for lunar gravity of −1.62 m/s².

## Write a plugin

Start with `myaku plugins new ID SCENE ENTITY` or copy the example to
`plugins/<id>/plugin.json`. Match the `id` to the directory and edit the
targets, ranges and controls. Use
`myaku plugins schema` to print the generated manifest JSON Schema.
`myaku plugins list` reports invalid local entries alongside valid ones.
Locking also validates the capability and dependency rules.

- Use `ContentOnly`, scope `Editor` or `Lab`, and `SimAffecting`. Each
  extension has a unique `name`, a `summary`, a fixed `target` and a `schema`.
  Plugin IDs and method names start with an ASCII lowercase letter, followed
  by lowercase letters, digits or underscores, up to 48 characters total.
  Avoid Lua keywords and reserved filenames. The host constructs the full
  `myaku.ext.<id>.<name>` path. Optional `tags` use gameplay tag syntax.
- Declare `scene.patch` for edits, `ext.mcp` for Code Mode and `studio.panel`
  for a drawer. Set `"mcp": false` on a drawer-only operation. Omit
  `ui_schema` for an operation offered only in Code Mode. At least one entry
  point is required. These are the only supported local grants.
- Use a closed object schema with `additionalProperties` set to `false`.
  Give every property type `number`, a finite `minimum` and `maximum` within
  ±100000 and an in-range `default`. Entity fields are `x`, `y`, `z`,
  `half_x`, `half_y`, `half_z`, `radius`, `mass`, `friction` and `restitution`.
  The special target `__scene__` accepts `gravity_x`, `gravity_y`, `gravity_z`
  and `sun_intensity`. In 2D, use `x`, `y`, `mass`, `friction`, `restitution`
  or the scene's `gravity_x` and `gravity_y`. The scene's physics constraints
  still apply.
- Give `ui_schema` a `title` and ordered `controls`. Each control names a
  unique schema `field`, a `label`, a `"widget": "slider"` and a positive
  `step` no larger than the range. Bounds come from the same schema used by
  Lua. A drag changes just that field.
- Keep the manifest under 64 KiB. There can be up to 32 plugins, 32 overrides
  per plugin and 128 overrides total. The host reads only direct local
  manifests and the project lockfile. It rejects symlinks, duplicate JSON
  keys, unknown fields, scripts, callbacks and extra capabilities. A mod has
  no file, process or network API. The existing MCP file-write permission
  remains separate.

## Pin a selection

Review the files first. `myaku plugins lock bounce mymod` replaces the
entire selection after validation. Include every required plugin explicitly.
The host resolves `requires`, `load_before` and `load_after` using the plugin
dependency graph. [myaku.lock](../myaku.lock) records order, versions,
grants and BLAKE3 hashes of the typed manifests, toolchain and required units.
Formatting and JSON property order do not affect the hash. Check the lockfile
into the project along with the reviewed manifests.

Discovery and locking leave running sessions alone. Pass `--plugins` to
opt in at startup. A missing or stale lock stops that request. After editing
a manifest, review the change, lock the full selection again and restart the
session. Omit the switch to start without mods, even with a lockfile present.

## Ship the result

Bake a locked Code Mode preset from the source scene in a private world.
Choose a new JSON file under `scenes/`. Existing files are refused.

```sh
myaku plugins bake myaku.ext.bounce.launch scenes/sandbox3d.json scenes/bouncy3d.json
myaku-player --sandbox3d --scene scenes/bouncy3d.json
```

Baking uses the declared defaults, independently of unsaved Studio edits.
Ship the new scene with its regular project assets and prefabs. The player
needs neither the plugin directory nor the lockfile. No Lua, Studio or local
plugin host is linked into the player.
