# CLAUDE.md — Pac-Man Batch Script Project

## Project Overview
A fully playable Pac-Man clone written in **Windows Batch Script (.bat)**, targeting Windows 10.
Hobbyist passion project — authentic 1980 arcade behavior, not a simplified clone.

## File Structure
| File | Role |
|---|---|
| `NewPacRunO.bat` | Main game engine — movement, rendering, game loop |
| `NewPacGenQ.bat` | Map generator — parses ASCII art maze, outputs `pacMap02.dat` |
| `pacConfig.bat` | Centralized constants, colors, display positions — no `setlocal` |
| `pacMap02.dat` | Generated map data file (do not hand-edit) |

**Active development target: `NewPacRunO.bat`**

---

## Data Architecture

### pacMap02.dat Sections
- `[VISUAL]` — ASCII display rows
- `[MOVEMENT]` — `x,y,value` grid (tile types)
- `[NODES_CONNECTED]` — Intersection graph with distances (U/D/L/R neighbors + Manhattan dist)
- `[PELLETS]` — Pellet state per coordinate
- `[POWER_PELLETS]` — Power pellet locations
- `[SPAWN_LOCATIONS]` — Named spawn coords for all entities

### Runtime Arrays
- `roadMapData[x,y]` — Tile type at coordinate
- `mazeDisplayData[x,y]` — Visual character at coordinate
- `Ghost[index,property]` — Ghost state (x, y, dir, node, name, mode)
- `node[n,X/Y/U/D/L/R/distU...]` — Node graph loaded from dat file

### Tile Types
| Value | Meaning |
|---|---|
| 0 | Wall |
| 1 | Straight path (corridor) |
| 2 | Tunnel (slow zone) |
| 3 | T-junction |
| 4 | 4-way intersection |
| 5 | Corner: Up+Right |
| 6 | Corner: Right+Down |
| 7 | Corner: Up+Left |
| 8 | Corner: Down+Left |
| 9 | Teleport zone |
| 10 | Gate node — EYES arriving: bump Y+1, set globalPhase; CHASE/SCATTER: normal pathfinding |
| 11 | Ghost house only — forced UP; gate tile and Pinky's center spawn |
| 12 | Ghost house only — forced RIGHT; marks Inky's spawn position |
| 13 | Ghost house only — forced DOWN; defined but not currently stamped |
| 14 | Ghost house only — forced LEFT; marks Clyde's spawn position |

---

## Ghost AI

### Ghost Indices
| Index | Name | Behavior |
|---|---|---|
| 0 | Blinky | Direct chase — nearest neighbor node to Pac-Man's node |
| 1 | Pinky | Ambush — targets node closest to 4 tiles ahead of Pac-Man |
| 2 | Inky | Flanking — uses Blinky's node as a vector reference |
| 3 | Clyde | Shy — chases when far, scatters to corner when close |

Ghosts never target Pac-Man's tile directly — direction is chosen by comparing neighbor-node Manhattan distances to a target node.

### Movement Model
- Navigate node-to-node along the intersection graph
- `GetBestDirection` — core pathfinding function; do not refactor without flagging
- `pacManNodeID` cached once per game loop tick after Pac-Man moves; not recomputed inside `GetBestDirection`
- Direction pre-filtering: `GetBestDirection` checks `nodeConn` to skip no-neighbor and reverse directions before calling `CheckDir` — typically reduces 4 checks to 2 at T-junctions
- Hot path uses two-set expansion (`set "v=!x!" / !arr[%v%]!`) — no `for /F`, no child-process overhead

### State Machine

**States**
| State | Behaviour |
|---|---|
| `SPAWN` | Sitting in house, waiting for release timer (Pinky/Inky/Clyde only) |
| `LEAVING` | Moving toward gate node via house tiles, then normal movement |
| `CHASE` | Personality targeting, governed by master timer |
| `SCATTER` | Corner targeting, governed by master timer |
| `FRIGHTENED` | Random at intersections, slow, edible |
| `EYES` | Eaten, double speed, targets gate node |
| `ENTERING` | Inside house, moving horizontally toward own spawn tile |
| `RECHARGE` | At own spawn tile, recharge timer counts down |

Blinky skips `SPAWN` and `LEAVING` — starts directly in `CHASE`.

**Transitions**
```
SPAWN ──(release timer)──► LEAVING
LEAVING ──(reaches gate node)──► CHASE or SCATTER  (per master timer phase)
CHASE ◄──(master timer)──► SCATTER
CHASE/SCATTER ──(power pellet)──► FRIGHTENED
FRIGHTENED ──(timer expires)──► CHASE or SCATTER  (per master timer phase)
FRIGHTENED ──(eaten)──► EYES
EYES ──(reaches gate node)──► ENTERING  (target set to own spawn tile)
ENTERING ──(reaches spawn tile)──► RECHARGE
RECHARGE ──(timer expires)──► LEAVING
```

**ENTERING movement** — horizontal only: move R if `ghostX < spawnX`, move L if `ghostX > spawnX`, transition to RECHARGE when equal.

**Master Timer** — global, affects only ghosts in `CHASE` or `SCATTER`. Scaled ×10 for batch:
```
Scatter 70 → Chase 200 → Scatter 70 → Chase 200 → Scatter 50 → Chase 200 → Scatter 50 → Chase ∞
```

**Ghost Eaten Rules**
- Being eaten does NOT force direction reversal
- Ghost in `EYES` mode stays `EYES` through a new power pellet — does not re-frighten
- Score chain: 200 → 400 → 800 → 1600
- State priority: `EYES` > `ENTERING` > `RECHARGE` > `LEAVING` > `FRIGHTENED` > `CHASE`/`SCATTER` > `SPAWN`

**Target Ownership**
- Targets stored per-ghost (`Blinky_targetX/Y` etc.), updated each game step
- Pathfinding never inspects mode — reads stored target only
- Target overridden to gate node coordinates when a ghost is eaten

---

## Coding Conventions

### Variable Naming
- Entity coords: `PacmanX`, `PacmanY`
- Ghost arrays: `BlinkyX`, `BlinkyY`, `Blinky_direction` etc. — named vars per ghost, not `Ghost[index,property]`; direct lookup is faster than two-set array access in individual move functions
- Constants: `ALL_CAPS` — defined in `pacConfig.bat`
- Temporary/local: `camelCase`

### Batch Rules
- `setlocal EnableDelayedExpansion` at top of any script that modifies vars in loops
- `pacConfig.bat` must NOT use `setlocal` — variables must transfer to caller
- Indirect array access: `call set "var=%%array[%x%,%y%]%%"`
- Cursor positioning: `%ESC%[row;colH`
- No `cls` in game loop — use targeted cursor overwrites

### Performance
- Minimize nested loops in the render path
- Pre-calculate node connections at load time
- Ghost pathfinding recalculates only at node tiles, not every tile
- Use `if "!var!"==""` not `if not defined` after dynamic resolution

---

## Timing Model

Arcade: 60 FPS, Pac-Man at 10 tiles/sec. Batch: ~1 tile/sec iteration — approximately 10× slower.
All timers scaled by move count, not real-world seconds, so strategic pressure is preserved.

| Timer | Arcade | Batch |
|---|---|---|
| Ghost vulnerability (L1) | ~6 sec | ~60 moves |
| Fruit display | ~10 sec | ~100 moves |

When adjusting timers, think in **moves**. Values in `pacConfig.bat` are already scaled on this basis.

---

## My Role / Your Role
**I supply architecture and judgment. You implement.**

- Implement freely within established patterns
- **Flag before changing**: array naming, pathfinding logic, dat file format, pacConfig structure
- When porting from older prototypes, preserve behavior exactly — refactor separately
- Comment batch workarounds that look weird — explain why
- **Speak up** when data is missing, ambiguous, or contradictory

---

## Current Status

**Done**
- [x] Map loading and display
- [x] Pac-Man movement with pellet collection
- [x] All 4 ghost AIs — CHASE, SCATTER, FRIGHTENED, EYES
- [x] Look-ahead pre-computation (pending direction stored one intersection ahead)
- [x] Ghost phase system — global CHASE/SCATTER timer, ReverseGhosts on phase change
- [x] Deferred reversal — `*Reverse=1` flags set on phase change; flip fires in MoveGhost on next tile entry; FRIGHTENED/EYES exempt
- [x] Frightened mode — deferred reversal, random intersection movement, flashing render
- [x] Ghost eating — score chain 200→400→800→1600, EYES mode return to house
- [x] Power pellet flash system
- [x] Fruit system — spawn, timer, eating, per-level bonus
- [x] Level completion and pellet reset from backup arrays
- [x] External diagnostics panel (`diagnostics.bat`)
- [x] Speed system — 12-bit binary patterns indexed by `gameStep %% 12`; per-level normal/vuln/tunnel speeds; Elroy 1+2 for Blinky
- [x] `:StartLevel` — wires speed patterns, elroy thresholds, vulnerability duration, and phase init per level
- [x] `pacConfig.bat` consolidation — `Opposite[]` and `phaseType[]/phaseDuration[]` moved from RunO; dead wall color block and unused tile constants removed

**Known Issue**
- Diagnostics ghost mode display is stale for CHASE/SCATTER — per-ghost mode vars (`Blinky_mode` etc.) only update on FRIGHTENED/EYES; targeting is correct (uses `globalPhase`). Fix deferred.

**Next**
- [ ] Frightened mode — review and polish existing implementation
- [ ] Ghost house lifecycle: SPAWN → LEAVING and EYES → ENTERING → RECHARGE → LEAVING
- [ ] Pellet-count based ghost release timing (Pinky/Inky/Clyde)
- [ ] Lives system and Pac-Man death
- [ ] Score and lives display

---

## Platform
- Windows 10 — no Win11 assumptions
- CMD only — watch for `&&` separator differences vs PowerShell
- ANSI escape codes enabled via registry or `CHCP 65001`
