# Editing 2D scenes in Studio

Run `myaku studio` in a project to open the entry scene from `game.json`, or
run `myaku studio scenes/main.json` to choose a file. The scene starts paused.

- Click a sprite, shape, label or hierarchy row to select it. The Inspector
  shows its position in metres and, for a kit, logical pixels.
- Drag to preview a move. Green means it passes the layout checks. Red shows
  a problem in the Inspector. Release to commit one move or press Esc to cancel.
  The Inspector’s X and Y buttons nudge the selection by one snap step.
- Click **Snap** to cycle increments. Kit displacements use whole pixels
  (16 px per metre). Crypt navigation uses five-pixel cells. Ordinary scenes
  offer 0.25 m, 1 m and free dragging. With snapping off, nudges move 0.01 m.
- Scroll to zoom, right-drag to pan, press **F** to frame the selection and
  click **Fit** to restore the full view.
- **Art** shows the starter game. **Markers** shows the whole authored layout,
  including patrol endpoints. On a tall enough window the platformer also
  shows a clickable overview below the camera. Both views support dragging.
- **Tape** starts enabled in a generated game and supplies recorded controls
  from `scenarios/play.json`. Switch it off for neutral input. **Space**
  pauses or resumes, **Step +1** advances a tick and **To start** rewinds
  with edits intact. Use `myaku play` to control the character yourself.
  An ordinary scene runs its 2D physics.
- In `platformer2d`, [compare the next jump](studio-history.md#compare-two-jumps)
  with **Ghost**. **Try jump** plays the changed recording in memory.
  **Reset trial** restores the original. Neither action writes the tape.
- **Undo** and **Redo** step through authored changes. **Save Scene** writes
  the current starting layout to the loaded file. Simulation alone never
  changes those starting positions. A changed or deleted file blocks saving.

Studio prints a local MCP address and Bearer token on stderr on startup without
writing to the project directory. To choose a port, run
`myaku studio --mcp-http 127.0.0.1:7788`. Pass `--token-file PATH` only when you
explicitly want the token written to a file inside the workspace.

Studio follows committed edits from its connected agent. A new edit during a
drag cancels that preview. Use **Before** and **After** in Agent Activity to
inspect a revision and **Live** to resume editing. If a kit layout is invalid,
Studio keeps its markers editable and explains what needs fixing. A local
save does not grant the agent permission to write files.
