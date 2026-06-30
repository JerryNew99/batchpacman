# BatchPac — Architecture & File Overview

A Pac-Man clone written in **native Windows Batch** (`cmd.exe`), rendered with ANSI
escape sequences and a hand-built 8×8 sprite font. This document explains what each
file does and how the pieces fit together. For how to *play*, see [README.md](README.md).

> Fan-made, non-commercial, educational project. Not affiliated with Bandai Namco.

---

## 1. The pipeline

The project is three stages: **design a maze → generate a data file → play it.**

```
  ASCII maze                map01.dat                    live game
  (mapRow[] strings)        (parsed sections)               (conhost + ANSI)
  ┌───────────────┐  gen   ┌──────────────────┐  load     ┌──────────────────┐
  │ PacMazeGen.bat│ ─────▶ │  MAZE_DISPLAY    │ ────────▶ │   PacBatch.bat   │
  │  (+ editor)   │        │  ROAD_MAP        │           │   (game engine)  │
  └───────┬───────┘        │  COORDINATE_MAP  │           └────────┬─────────┘
          │                │  NODE_CONNECTIONS│                    │
          │ calls          │  PELLETS         │           calls    │ calls
          ▼                │  SPAWN_LOCATIONS │                    ▼
  ┌───────────────┐        └──────────────────┘          ┌──────────────────┐
  │ PacConfig.bat │◀────────── shared constants ─────────▶│   hscore.bat     │
  │ (constants)   │      (colors, glyphs, timing…)        │ (high scores)    │
  └───────────────┘                                       └──────────────────┘
```

- **`PacMazeGen.bat`** turns a hand-drawn ASCII maze into `map01.dat` (display data,
  pathfinding grid, junction graph, pellet + spawn coordinates). Run it once whenever the
  maze changes.
- **`PacBatch.bat`** is the game engine. It loads `map01.dat`, runs the game loop, and
  draws everything.
- **`PacConfig.bat`** holds every constant (colors, sprite glyphs, fruit table, ghost
  timing) and is `call`ed by *both* the generator and the engine so they agree on values.
- **`hscore.bat`** manages the high-score board at game end.

---

## 2. Files

### Shipping set (needed to play)

| File | Role |
|------|------|
| **`PacBatch.bat`** | The game engine. Data loading, game loop, movement, ghost AI, rendering, scoring. ~1700 lines, 39 subroutines. |
| **`PacConfig.bat`** | Configuration & constants. Colors, sprite glyphs, fruit/ghost tables, phase + frightened timing, validation. **No `setlocal`** so its variables flow into the caller's scope. |
| **`map01.dat`** | The compiled maze: metadata header + six data sections (see §4). Generated, not hand-edited. |
| **`hscore.bat`** | Submits a score, sorts the top-10 board, lists it, and (in-game) shows the replay prompt. |
| **`highscores.txt`** | The board itself — ten `score,initials` lines, sorted descending. Read directly by the game for the HUD high score. |
| **`BatchPac8x8.ttf`** | Custom 8×8 bitmap font. The sprites live in the Unicode Private Use Area (U+E000+); the terminal must use this font to see them (see §7). |
| **`README.md`**, **`LICENSE`** | Project intro and license. |

### Tools / auxiliary (not needed at runtime)

| File | Role |
|------|------|
| **`PacLevelEditor.html`** | Browser maze editor. Draw a level visually; exports the `set "mapRow[N]=…"` block that `PacMazeGen.bat` consumes (auto-detects width/height, recomputes box-drawing wall glyphs from neighbors). |
| **`flont.java`** | A React font-editor component (JS, despite the `.java` name) for designing the BatchPac 8×8 glyphs. Dev tool. |

---

## 3. The game engine (`PacBatch.bat`)

### Startup

1. `call PacConfig.bat` — load all constants (bails on error).
2. Hide the cursor, set the black background, clear the screen (ANSI).
3. Read `map01.dat` line by line: parse the `#` metadata (width/height) then dispatch
   each row to the active `[SECTION]` handler.
4. Compute display offsets, then **build the cell-render cache** (`:BuildCellDrawCache`) —
   see §5.
5. Read line 1 of `highscores.txt` for the HUD high score.

### The tick model

The game is **turn-based**, not real-time. Each pass through `:gameLoop`:

1. Reads input (non-blocking) and moves Pac-Man one tile if a direction is queued.
2. Eats pellets / power pellets, fruit, and resolves ghost collisions.
3. Moves each ghost one step (`:MoveGhost` ×4).
4. Checks death / win.
5. Buffers all draw output into a single string `out`, then **flushes once** per tick.
6. Waits out the remainder of the tick (`~1s`, via `:DelayCs` busy-wait on the wall clock —
   no process spawn).

`gameStep` increments each tick and drives animation frame parity (sprite mouth, ghost
body A/B).

### Movement & speed

Entities use **12-bit binary speed patterns** (`1`=move, `0`=skip this tick), defined per
level in `PacConfig.bat` (e.g. `GHOST_NORMAL_L1=111011101110` ≈ 75%). Tunnels and
frightened state swap in slower patterns; Cruise Elroy swaps in faster ones as pellets run
low.

### Ghost AI

Each ghost (`BLINKY`, `PINKY`, `INKY`, `CLYDE`) has a **mode**:

- **SCATTER** — head for a fixed off-map corner (never reachable, so it circles).
- **CHASE** — head for a per-ghost target tile (Blinky = Pac-Man; Pinky = 4 ahead; Inky =
  vector doubled off Blinky; Clyde = chase/scatter by distance).
- **FRIGHTENED** — random turns; edible; flashes white as the timer expires.
- **EYES** — eaten; returns to the house, then respawns.

Turning happens **at tile centers**: `:GetBestDirection` measures squared Euclidean
distance from each candidate tile to the target and picks the smallest (`:CheckDir`),
arcade-style. A global **phase sequence** (`SCATTER→CHASE→…`, durations scaled ×10 from
arcade) flips all ghosts between SCATTER and CHASE and triggers a deferred reversal.

### Scoring

Pellets/power pellets/fruit/ghost-chains add score; an extra life is awarded at a
threshold and then every 50,000. Once the live score passes the stored high score, the
HUD's HighScore field tracks it live. At game end, `:ShowBoardAndExit` always hands the
final score to `hscore.bat`, which returns `10` if the player chose to replay.

---

## 4. The data file (`map01.dat`)

A plain-text file: a `#`-comment metadata header, then `[SECTION]` blocks of CSV rows.
Current map is **35×27**, 258 pellets, 4 power pellets.

| Section | Contents |
|---------|----------|
| *metadata* | `# MAP_WIDTH`, `# MAP_HEIGHT`, pellet counts, version/compat tags. |
| `[MAZE_DISPLAY_DATA]` | `x,y,char` — the glyph drawn at each cell (walls, blanks, etc.). |
| `[ROAD_MAP_DATA]` | `x,y,value` — the **pathfinding grid** (`mazeMap`). Value legend below. |
| `[COORDINATE_MAPPING]` | `node,x,y` — coordinates of each junction node. |
| `[NODE_CONNECTIONS]` | per-node neighbor node IDs and step distances in each direction. |
| `[PELLETS]` | `x,y,value` — `1` = pellet, `2` = power pellet. |
| `[SPAWN_LOCATIONS]` | `type,x,y` — Pac-Man, fruit, ghost gate, and ghost spawns. |

**`mazeMap` value legend** (from the generator): `0` wall · `1` path · `2` tunnel ·
`3` T-junction · `4` 4-way · `5–8` corner types · `9` teleport · `10` ghost-gate node ·
`11–14` forced-direction cage tiles.

The generator builds the junction graph in `:StartPathing`: any tile with 3+ connections
becomes a node, corridors between nodes are walked to record links and real step
distances, and walks stop at teleports.

---

## 5. The rendering model

Output is **ANSI escape sequences written to conhost**. The bottleneck is not bytes — it's
the *number* of escape sequences conhost must parse/apply per frame (cursor moves + color
changes). The engine is built around minimizing that:

- **`cellDraw[x,y]` cache** — for every maze cell, a string of *(cursor-move + color + char)*
  is precomputed once (`:BuildCellDrawCache`), with the wall gradient color baked in per
  row. Erasing a moved entity is then a single cache lookup + write, with no per-frame color
  math.
- **One flush per tick** — all entity draws and restores are concatenated into `out` and
  emitted with a single `<nul set /p`. A steady frame is only ~10 positioned writes
  (~20 escape sequences, a few hundred bytes).
- **Static content drawn once** — the maze is drawn once per redraw; the HUD labels
  (`1UP`, `HScore`) are drawn by `:DrawHUDLabels` after each `cls`, not every tick. Only the
  score *value* redraws per frame.

**HUD layout:** two rows sit above the maze — labels at `MAP_OFFSET_Y-2`, values at
`MAP_OFFSET_Y-1`. `MAP_OFFSET_Y` must therefore be ≥ 3 (at `2`, the label row computes to
row 0, which the terminal clamps onto the value row). Lives + fruit history sit on the row
below the maze.

For a moving entity, the logical grid position (`PacmanX/Y`, `BlinkyX/Y`, …) is stored;
only the absolute screen cell (`MAP_OFFSET_X + x`, `MAP_OFFSET_Y + y`) is recomputed each
draw.

---

## 6. Configuration (`PacConfig.bat`)

One file, all constants, organized into boxed sections:

- **Display** — console size, map offsets, derived HUD/info/progress positions.
- **Colors** — ANSI/RGB palette; `PACMAN_COLOR` is the single source for Pac-Man yellow.
  *(Wall gradient colors are defined in the engine, not here.)*
- **Game elements** — pellet/power-pellet/blank/tunnel/teleport/gate chars + colors.
- **Speed patterns** — 12-bit movement masks per level/state.
- **Game constants** — opposite-direction lookup, tile-type IDs, ghost behavior distances.
- **Fruit / ghost / Pac-Man tables** — bonus values, sprite glyphs, lives, extra-life rules.
- **Sprite glyphs** — the BatchPac 8×8 PUA characters for every animation frame.
- **Timing tables** — per-level vulnerability durations, the chase/scatter phase sequence,
  Cruise Elroy thresholds, fruit appearance timing.
- **Validation** — fails fast if `ESC` or the display offsets aren't set.

Because there is **no `setlocal`** here, every `set` persists into whatever script `call`ed
it — this is how constants reach both the engine and the generator.

---

## 7. Fonts & glyphs

Sprites are real glyphs in `BatchPac8x8.ttf`, mapped into the Unicode Private Use Area so
they can be printed like any character. Rough map:

| Range | Sprites |
|-------|---------|
| `U+E000–E00F` | Pac-Man, 4 frames × directions |
| `U+E010–E017` | Ghost bodies, per direction, 2 anim frames |
| `U+E018–E01F` | Frightened body + eyes (EYES mode) |
| `U+E022–E029` | Fruit (cherry → key) |
| `U+E030–E03B` | Score popups (ghost chain + fruit values) |
| `U+E040` | Lives-row Pac-Man icon |
| `U+E041–E04D` | Death animation (13 frames) |

**The terminal/console must be set to the BatchPac 8×8 font** to render these; in any other
font they appear as blank/▯ boxes. `flont.java` is the editor used to design them.

---

## 8. High scores (`hscore.bat`)

- `hscore <score> play` — game mode: if the score cracks the top 10, prompts for initials,
  sorts it in, shows the board, then asks "play again?" (returns exit code `10` = replay,
  `0` = quit).
- `hscore` (no args) — just lists the board.
- `hscore reset` — clears to ten empty slots.

The board (`highscores.txt`) lives next to the script (`%~dp0`) so it works regardless of
the caller's working directory. Sorting pads scores to a fixed width for a correct numeric
descending `sort`, with a per-line sequence number as a tiebreaker so a new score outranks
an equal older one. The engine reads line 1 directly for its HUD high score.

---

## 9. Comment & style conventions

A consistent three-tier header hierarchy is used across the `.bat` files:

```
:: ╔══════════════════════════╗      Tier 1 — major section (box)
:: ║      Section Title       ║
:: ╚══════════════════════════╝

:: ═══ Subroutine Name ═══════…       Tier 2 — one per subroutine (heavy rule)

:: ── group within a routine ──…      Tier 3 — in-routine grouping (light rule)
```

Other conventions:

- **CRLF line endings + the UTF-8 BOM matter** for `cmd.exe` parsing — keep them. Editing
  with tools that emit LF will corrupt parsing; convert back to CRLF if needed.
  (`PacBatch.bat` carries a BOM; `PacConfig.bat`/`PacMazeGen.bat` do not — preserve each
  file's existing first bytes.)
- Inside `( … )` blocks, prefer `REM` over `::` (a `::` label inside parentheses can break
  parsing). `PacMazeGen.bat` uses `REM` as its body-comment style throughout.
- `PacMazeGen.bat` opens with an explicit *"make no updates without permission"* banner —
  treat that file conservatively.

---

## 10. Quick start for contributors

1. **Change the maze:** edit it in `PacLevelEditor.html`, export the `mapRow[]` block into
   `PacMazeGen.bat`, run `PacMazeGen.bat` to regenerate `map01.dat`.
2. **Tune gameplay:** edit constants in `PacConfig.bat` (speeds, timings, colors, fruit).
3. **Change engine behavior:** edit `PacBatch.bat`; subroutines are labeled with Tier-2
   headers for navigation.
4. **Run:** launch `PacBatch.bat` (it loads config + data and starts the loop).
