# Lantern challenge

This optional [local mod](plugins/crypt/plugin.json) works with a generated
`topdown2d` Lantern Crypt project. It moves the lantern north so a player
approaching from below must walk farther to collect it. A separate slider
sets how close the embers sit to the route. The original scene stays available.

From the engine checkout, copy the plugin into the generated project.
Replace the path with the directory containing that project's `game.json`.

```sh
project=/path/to/lantern-crypt
mkdir -p "$project/plugins"
cp -R examples/lantern-challenge/plugins/crypt "$project/plugins/"
cd "$project"
myaku plugins list
cat plugins/crypt/plugin.json
myaku plugins lock crypt
```

The lock command replaces the selection. Include any other plugins you
want to keep on the same command line. To try the two operations from an
MCP client, run its stdio server with the project as working directory.

```sh
myaku mcp --stdio --scene scenes/main.json --plugins
```

Use `search` with `{"query":"crypt","namespace":"ext"}`, then `describe`
with `{"paths":["myaku.ext.crypt.*"]}`. Send this Lua to `execute` for a
dry run that returns the new pickup and hazard coordinates.

```lua
myaku.ext.crypt.challenge()
myaku.ext.crypt.danger()
return {
  lantern = myaku.scene.inspect("lantern").position,
  embers = myaku.scene.inspect("embers").position
}
```

Both start at Y = −1.0625 m. The pickup moves to (−6.4375, −0.125) and
the embers to (−3.625, −0.75). At 16 logical pixels per metre, those
moves are 15 and 5 pixels north. The embers still reach the original path.
Try `myaku.ext.crypt.danger({ y = 0 })` to pass below them safely.
Use `commit: true` and `dry_run: false` to keep changes in that session.

With a Studio build supporting 2D scenes, run
`myaku studio scenes/main.json --plugins`. Each step of **Lantern Y (m)**
and **Danger Y (m)** is one logical pixel. Release the slider to commit.
**Revert** in the feed restores the previous value.

## Play a baked challenge

```sh
myaku plugins bake myaku.ext.crypt.challenge scenes/main.json scenes/challenge.json
myaku plugins bake myaku.ext.crypt.danger scenes/challenge.json scenes/hard.json
myaku-player --scene scenes/hard.json
```

The first output moves only the lantern. The second includes both edits.
Each command starts from the specified file and applies the preset's
defaults. Use fresh output names on subsequent runs. Keep the project's
`topdown2d` kit selection when choosing the baked scene in the player.
The player only needs the resulting scene and the game's usual assets.
See [Local scene mods](../../docs/local-plugins.md) for grants and rollback.

## Check the difference

From a fresh start, move north for 25 ticks and east for 40 ticks, then
interact. At (57, 122) the original lantern is within reach and the moved
one is too far away. Use 40 northward ticks instead and the straight route
at Y = 107 still reaches both pickups. Continuing east for 45 ticks across
the raised embers costs one heart. With the bypass at Y = 0 m, the same
walk leaves all three hearts.
