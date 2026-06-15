# NewPacRunO(3).bat — Needed Updates

These are the fixes and hardening updates from the code review, ordered by priority.

## 1. Fix possible extra parenthesis in the data loader

In the `[POWER_PELLETS]` loader block, make sure the structure is exactly this:

```bat
) else if "!currentSection!"=="POWER_PELLETS" (
    for /F "tokens=1,2,3 delims=," %%A in ("!line!") do (
        if not "%%A"=="" if not "%%B"=="" if not "%%C"=="" (
            set "powerPelletExists=1"
        )
    )
)
```

If there is one extra `)` after this section, Batch may fail with:

```text
) was unexpected at this time.
```

## 2. Move screen setup after `pacConfig.bat`

`ESC` is used before `pacConfig.bat` is loaded. Move the ANSI setup after the config call.

Use this order near startup:

```bat
call pacConfig.bat
if errorlevel 1 (
    echo ERROR: Could not load configuration
    pause
    exit /b 1
)

<nul set /p "=%ESC%[?25l"
<nul set /p "=%ESC%[40m"
<nul set /p "=%ESC%[2J"
```

## 3. Remove startup debug pause

Remove this block:

```bat
echo DEBUG: About to continue to game initialization...
pause
```

## 4. Fix EYES return-home logic using undefined `_hx` / `_hy`

Before comparing the ghost's position to its home tile, assign `_hx` and `_hy`.

Replace the affected EYES home-return section with:

```bat
set "_hx=!%ghostType%HomeX!"
set "_hy=!%ghostType%HomeY!"

set "_athome=0"
if !ghostX! EQU !_hx! if !ghostY! EQU !_hy! set "_athome=1"

if !_athome! EQU 1 (
    set "ghostMode=!globalPhase!"
) else if !ghostY! LSS !_hy! (
    set "ghostDir=D"
) else if !ghostY! GTR !_hy! (
    set "ghostDir=U"
) else if !ghostX! GTR !_hx! (
    set "ghostDir=L"
) else (
    set "ghostDir=R"
)
```

Also remove any debug echo/pause inside this EYES return-home section.

## 5. Fix dynamic array lookup in EYES double-speed cleanup

Inside parenthesized blocks, avoid using `%_x%` and `%_y%` immediately after assigning `_x` and `_y`.

Bad pattern:

```bat
set "_x=!BlinkyPrevX!" & set "_y=!BlinkyPrevY!" & set "_c=!mazeDisplayData[%_x%,%_y%]!"
```

Use this pattern instead:

```bat
set "_x=!BlinkyPrevX!"
set "_y=!BlinkyPrevY!"
call set "_c=%%mazeDisplayData[!_x!,!_y!]%%"
if "!_c!"=="" set "_c= "
call :SetCursorPosition !_x! !_y! MAP
call :ColorMazeChar "!_c!" !_y!
call :MoveGhost BLINKY
```

Apply the same structure for Pinky, Inky, and Clyde.

## 6. Decide whether Pac-Man should be blocked from tile `10`

Current pattern allows tile `10`:

```bat
if !targetTile! GTR 10 goto :eof
```

If tile `10` is the ghost gate and Pac-Man should not enter it, use either:

```bat
if !targetTile! GEQ 10 goto :eof
```

or:

```bat
if !targetTile! GTR 9 goto :eof
```

If Pac-Man intentionally can enter tile `10`, leave it alone and update the comment instead.

## 7. Prevent fruit respawn after death

If fruit spawn flags are level-scoped, do not reset them during `:PacmanDeath`.

Remove these from the death handler:

```bat
set "fruitSpawned1=0"
set "fruitSpawned2=0"
```

Otherwise, dying at or near an exact fruit threshold may allow a fruit to respawn unexpectedly.

## 8. Fix ghost tunnel speed tile lookup

Inside a parenthesized block, avoid using `%gsx%` / `%gsy%` if they were just assigned.

Replace this style:

```bat
set "gsTile=!roadMapData[%gsx%,%gsy%]!"
```

With:

```bat
call set "gsTile=%%roadMapData[!ghostX!,!ghostY!]%%"
```

Then compare as a string:

```bat
if "!gsTile!"=="2" (
    set "speedChar=!GHOST_TUNNEL_SPEED:~%speedBit%,1!"
) else (
    rem normal ghost speed logic here
)
```

## 9. Guard frightened movement from empty map lookups

Before numeric comparison, make sure `ftile` is not empty.

Use:

```bat
call set "ftile=%%roadMapData[!ftx!,!fty!]%%"
if "!ftile!"=="" goto :eof
if !ftile! GEQ 1 set "bestDirection=!fdir!"
```

This prevents Batch from evaluating an empty value as a number and throwing syntax errors.

## 10. Guard look-ahead tile checks from empty map lookups

Use:

```bat
call set "aheadTile=%%roadMapData[!aheadX!,!aheadY!]%%"
if "!aheadTile!"=="" goto :eof
if !aheadTile! EQU 3 set "aheadIsIntersection=1"
if !aheadTile! EQU 4 set "aheadIsIntersection=1"
```

## 11. Avoid `& :: comment` inside parenthesized blocks

Bad pattern:

```bat
set "pelletMapBackup[%%A,%%B]=%%C"  & :: Backup copy for level resets
```

Safer pattern:

```bat
set "pelletMapBackup[%%A,%%B]=%%C"
rem Backup copy for level resets
```

## 12. Avoid reusing `%%A` in nested `for` loops

If an outer `for` already uses `%%A`, do not reuse `%%A` in an inner loop.

Use something like:

```bat
for /F "tokens=1,2 delims=," %%G in ("!line!") do (
    if "%%G"=="GATE_NODE" set /a "gateNodeID=%%H"
)
```

## 13. Prefer `exit /b` over `exit`

Replace:

```bat
exit
```

With:

```bat
exit /b
```

This avoids closing the whole console unless that is intentional.

## Suggested fix order

1. Remove debug pauses.
2. Fix EYES `_hx` / `_hy` home-return logic.
3. Confirm/fix the `[POWER_PELLETS]` parenthesis structure.
4. Move ANSI screen setup after `pacConfig.bat`.
5. Fix dynamic array lookup timing issues in ghost cleanup and tunnel speed.
6. Add empty-value guards to frightened and look-ahead tile checks.
7. Decide whether tile `10` should be blocked from Pac-Man.
8. Remove fruit flag reset from death handler if fruit should only spawn once per level.
9. Clean up `& ::` comments and nested loop variables.
10. Replace bare `exit` with `exit /b`.

## Main theme

Most of these are not architecture problems. The game structure is good. The main risk is Batch expansion timing inside parenthesized blocks, plus rare-path behavior such as frightened movement, eaten ghost return, and death/reset transitions.
