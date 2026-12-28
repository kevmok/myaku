# Stylized procedural scenes in v0.3.1

Start the lab in the project root with `myaku mcp --stdio --scene scenes/sandbox3d.json --allow-writes`.
Use `search` with namespace `procgen` and `describe` with paths such as
`procgen.rock`, `render.art_direction`, and `vfx.play`. Run the Lua examples below
through `execute`. These are operations inside the existing three MCP tools.

## Compare two seeds

Use the default dry run. Each trial starts from the same checkpoint. The contact
sheets survive rollback as artifacts. Both the inner assertion and the outer
`rollback_verified` and `pre_hash == post_hash` check cover the generated stage.

```lua
local base = myaku.sim.hash()
local result = myaku.sim.sweep({
  candidates = {7, 8},
  each = function(seed)
    local rock = myaku.procgen.rock({
      id='stone', seed=seed, at={1.6,0.4,1}, toon=true
    })
    local sheet = myaku.render.contact_sheet({
      frames=2, ticks=12, width=320, height=180
    })
    return {hash=rock.hash, triangles=rock.triangles, uri=sheet.uri}
  end
})
assert(myaku.sim.hash() == base)
return result
```

## Cook and play

For this execution set `commit=true` and `dry_run=false`. A commit keeps the stage
in the session. Cooking writes the scene and its referenced assets to a pack.
Reloading a source scene starts a fresh stage.

```lua
myaku.procgen.tree({id='tree', seed=37, preset='autumn', at={-2,0,-1}})
myaku.procgen.rock({id='stone', seed=7, at={1.6,0.4,1}, toon=true})
myaku.procgen.tile({id='lawn', preset='turf', scale=4, at={0,0.025,0}})
myaku.procgen.prop({id='chest', preset='oak', at={0,0.55,2}, toon=true})
myaku.render.art_direction({
  palette='stylized', style='anime-cel', art={moss=0.22, haze=0.15}
})
myaku.vfx.play({preset='slash.arc_quick', at={0,2.5,1}})
return myaku.procgen.cook('build/demo.mpak')
```

```sh
myaku-player --sandbox3d --scene scenes/sandbox3d.json --pak build/demo.mpak
```

A repeated cook returns the same `manifest_blake3` and `cached=true` when all
bytes match. The player decodes baked geometry, sway weights, PBR maps and
resolved effect recipes from `generated/stage.json`. The stage supports up to
16 named placements and eight effects, with a 60 MiB limit on its encoded data.
Reusing an ID replaces the placement. `myaku.procgen.clear()` also clears the
lighting overrides and effects. Use `myaku.vfx.recipes()` to list the project's
presets and looks.

## Rendering and evidence

Scene JSON accepts `presentation.style` and `presentation.art`. The neutral
palette leaves existing Lit materials unchanged. The stylized palette adjusts
sun, shadows, distance haze, rim light, foliage and upward-facing moss.
Tint fields accept linear RGB objects such as `{"r":0.72,"g":0.74,"b":0.92}`.
Toon materials add lighting bands and a rim even with the neutral palette.

For decorative sparkles, petals and leaves, supply `PbrSceneDesc.analytic_particles`
with birth records, the simulation tick rate, evaluation tick and interpolation
fraction. The vertex shader evaluates drag and gravity directly from each birth.
The CPU gameplay particle systems and simulation step remain independent.

The catalog marks configuration and recipe descriptions as `.Structural`.
Geometry counts, hashes and captured frames are `.Observed`. Reserve `.Causal`
for controlled interventions that establish the effect being claimed.
