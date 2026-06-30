
@echo off
chcp 65001 >nul
setlocal EnableDelayedExpansion

call PacConfig.bat
if errorlevel 1 (
    echo ERROR: Could not load configuration
    pause
    exit /b 1
)

set "BG_BLACK=%ESC%[48;2;0;0;0m"

:: Hide cursor for cleaner display
<nul set /p "=%ESC%[?25l"

:: Set background to authentic Pacman black
<nul set /p "=%ESC%[40m"
<nul set /p "=%ESC%[2J"

:: Wall gradient: one true-spectral color per maze row (green 530nm -> violet
:: 400nm), generated at runtime by colorgen.bat. Built once by :BuildRowGradient
:: into ROWCOL_<row>; the renderer and cell-draw cache just look it up.

echo %GRAY%════════════════════════════════════════════════════════════════════════════════════════════════════════════════════
echo.

if not exist "map01.dat" (
    echo %RED%ERROR: map01.dat not found! Run PacMazeGen.bat first.
    pause
    exit /b 1
)

:: ╔════════════════════════════════════════════╗
:: ║                Data Loading                ║
:: ╚════════════════════════════════════════════╝

echo %CYAN%Loading compatible data from map01.dat...

:: Initialize variables - will be overridden by metadata
set "currentSection="
set /a "MAP_WIDTH=0"
set /a "MAP_HEIGHT=0"
set /a "pelletsRemaining=0"
set /a "powerPelletCount=0"
set /a "pacManSpawnX=0"
set /a "pacManSpawnY=0"
set /a "ghostGateX=0"
set /a "ghostGateY=0"
set /a "blinkySpawnX=0"
set /a "blinkySpawnY=0"
set /a "pinkySpawnX=0"
set /a "pinkySpawnY=0"
set /a "inkySpawnX=0"
set /a "inkySpawnY=0"
set /a "clydeSpawnX=0"
set /a "clydeSpawnY=0"
set /a "fruitX=0"
set /a "fruitY=0"

:: Load map: parse metadata, then dispatch section rows
for /F "usebackq delims=" %%A in ("map01.dat") do (
    set "line=%%A"
    
    :: Parse metadata from comments first
    if "!line:~0,1!"=="#" (
        if not "!line:MAP_WIDTH=!"=="!line!" (
            for /F "tokens=2 delims==" %%W in ("!line!") do set /a "MAP_WIDTH=%%W"
            echo %CYAN%  Found MAP_WIDTH: !MAP_WIDTH!
        )
        if not "!line:MAP_HEIGHT=!"=="!line!" (
            for /F "tokens=2 delims==" %%H in ("!line!") do set /a "MAP_HEIGHT=%%H" 
            echo %CYAN%  Found MAP_HEIGHT: !MAP_HEIGHT!
        )
    )
    
    :: Process data sections
    if not "!line!"=="" if not "!line:~0,1!"=="#" (
        
        if "!line!"=="[MAZE_DISPLAY_DATA]" (
            set "currentSection=MAZE_DISPLAY_DATA"
            echo %CYAN%  Loading maze display data...
        ) else if "!line!"=="[ROAD_MAP_DATA]" (
            set "currentSection=ROAD_MAP_DATA"
            echo %CYAN%  Loading road map data...
        ) else if "!line!"=="[COORDINATE_MAPPING]" (
            set "currentSection=COORDINATE_MAPPING"
            echo %CYAN%  Loading coordinate mappings...
        ) else if "!line!"=="[NODE_CONNECTIONS]" (
            set "currentSection=NODE_CONNECTIONS"
            echo %CYAN%  Loading node connections...
        ) else if "!line!"=="[SPAWN_LOCATIONS]" (
            set "currentSection=SPAWN"
            echo %CYAN%  Loading spawn locations...
        ) else if "!line!"=="[PELLETS]" (
            set "currentSection=PELLETS"
            echo %CYAN%  Loading pellet data...
        ) else if "!line!"=="[POWER_PELLETS]" (
            set "currentSection=POWER_PELLETS"
            echo %CYAN%  Loading power pellet data...
        ) else (
            :: Dispatch the line to its active section handler
            if "!currentSection!"=="MAZE_DISPLAY_DATA" (
                for /F "tokens=1,2* delims=," %%X in ("!line!") do (
                    if not "%%X"=="" if not "%%Y"=="" if not "%%Z"=="" (
                        set "mazeDisplayData[%%X,%%Y]=%%Z"
                    )
                )
            ) else if "!currentSection!"=="ROAD_MAP_DATA" (
                for /F "tokens=1,2,3 delims=," %%X in ("!line!") do (
                    if not "%%X"=="" if not "%%Y"=="" if not "%%Z"=="" (
                        set "roadMapData[%%X,%%Y]=%%Z"
                    )
                )
            ) else if "!currentSection!"=="COORDINATE_MAPPING" (
                for /F "tokens=1,2,3 delims=," %%X in ("!line!") do (
                    if not "%%X"=="" if not "%%Y"=="" if not "%%Z"=="" (
                        set "coord[%%X,%%Y]=%%Z"
                        set "nodeX[%%Z]=%%X"
                        set "nodeY[%%Z]=%%Y"
                    )
                )
            ) else if "!currentSection!"=="NODE_CONNECTIONS" (
                for /F "tokens=1,2,3 delims=," %%A in ("!line!") do (
                    if not "%%A"=="" if not "%%B"=="" if not "%%C"=="" (
                        set "nodeConn[%%A,%%B]=%%C"
                    )
                )
            ) else if "!currentSection!"=="SPAWN" (
				for /F "tokens=1,2,3 delims=," %%A in ("!line!") do (
					if not "%%A"=="" if not "%%B"=="" if not "%%C"=="" (
						if "%%A"=="PACMAN_SPAWN" (
							set /a "pacManSpawnX=%%B"
							set /a "pacManSpawnY=%%C"
						) else if "%%A"=="GHOST_GATE" (
							set /a "ghostGateX=%%B"
							set /a "ghostGateY=%%C"
						) else if "%%A"=="BLINKY_SPAWN" (
							set /a "blinkySpawnX=%%B"
							set /a "blinkySpawnY=%%C"
						) else if "%%A"=="PINKY_SPAWN" (
							set /a "pinkySpawnX=%%B"
							set /a "pinkySpawnY=%%C"
						) else if "%%A"=="INKY_SPAWN" (
							set /a "inkySpawnX=%%B"
							set /a "inkySpawnY=%%C"
						) else if "%%A"=="CLYDE_SPAWN" (
							set /a "clydeSpawnX=%%B"
							set /a "clydeSpawnY=%%C"
						) else if "%%A"=="FRUIT_SPAWN" (
							set /a "fruitX=%%B"
							set /a "fruitY=%%C"
						)
					)
					:: GATE_NODE is 2-token only — handle separately
					for /F "tokens=1,2 delims=," %%G in ("!line!") do (
						if "%%G"=="GATE_NODE" set /a "gateNodeID=%%H"
					)
				)
            ) else if "!currentSection!"=="PELLETS" (
                :: Hybrid pellet loading - unified storage + power pellet position tracking + backup copy
                for /F "tokens=1,2,3 delims=," %%A in ("!line!") do (
                    if not "%%A"=="" if not "%%B"=="" if not "%%C"=="" (
                        set "pelletMap[%%A,%%B]=%%C"
                        set "pelletMapBackup[%%A,%%B]=%%C"
                        set /a "pelletsRemaining+=1"
                        
                        :: If this is a power pellet (value=2), also store position for flashing
                        if "%%C"=="2" (
                            set "powerPelletX_!powerPelletCount!=%%A"
                            set "powerPelletY_!powerPelletCount!=%%B"
                            set /a "powerPelletSX_!powerPelletCount!=MAP_OFFSET_X+%%A"
                            set /a "powerPelletSY_!powerPelletCount!=MAP_OFFSET_Y+%%B"
                            set /a "powerPelletCount+=1"
                        )
                    )
                )
            ) else if "!currentSection!"=="POWER_PELLETS" (
                :: Power pellet rows: just count them
                for /F "tokens=1,2,3 delims=," %%A in ("!line!") do (
                    if not "%%A"=="" if not "%%B"=="" if not "%%C"=="" (
                        :: Simply acknowledge power pellet exists - no complex processing
                        set "powerPelletExists=1"
                    )
                )
            )
        )
    )
)

set /a "powerPelletMaxIndex=powerPelletCount-1"
echo %GREEN%Data loaded successfully! Map: !MAP_WIDTH! x !MAP_HEIGHT! - Pellets: !pelletsRemaining! - Power: !powerPelletCount!


:: Recalculate display offsets now that MAP_WIDTH and MAP_HEIGHT are loaded
set /a INFO_OFFSET_X=MAP_OFFSET_X+MAP_WIDTH+2
set /a INFO_OFFSET_Y=MAP_OFFSET_Y

:: Message row — 3 below the ghost gate, shared by READY and GAME OVER
:: X is independent: READY is 2 left of gate center, GAME OVER is 4 left (wider text)
set /a MSG_Y=MAP_OFFSET_Y+ghostGateY+3
set /a READY_MSG_X=MAP_OFFSET_X+ghostGateX-2
set /a GAMEOVER_MSG_X=MAP_OFFSET_X+ghostGateX-4

:: Pause message — one line, horizontally centered, 2 rows below the maze bottom (len of "Paused, Press P to continue" = 27)
set /a PAUSE_MSG_Y=MAP_OFFSET_Y+MAP_HEIGHT+1
set /a PAUSE_MSG_X=MAP_OFFSET_X+(MAP_WIDTH-27)/2
if !PAUSE_MSG_X! LSS %MAP_OFFSET_X% set /a PAUSE_MSG_X=MAP_OFFSET_X

:: Top HUD coords (computed once). Labels are static (drawn by :DrawHUDLabels after each cls); only values redraw per frame.
set /a HUD_LBL_Y=MAP_OFFSET_Y-2
set /a HUD_VAL_Y=MAP_OFFSET_Y-1
set /a HUD_1UP_X=MAP_OFFSET_X+3
set /a HUD_SCORE_X=MAP_OFFSET_X+2
set /a HUD_HI_X=MAP_OFFSET_X+MAP_WIDTH-9

:: Set ghost scatter coordinates now that dimensions are known
call :SetGhostScatterCoordinates

:: Precompute per-cell restore strings (cursor move + color + char, gradient baked in)
echo %CYAN%Building cell render cache...
call :BuildCellDrawCache

echo.
echo DEBUG: About to continue to game initialization...
echo %BRIGHT_YELLOW%Controls: W/A/S/D=Move P=Pause/unPause L=add Life X=Exit
pause

:: ╔════════════════════════════════════════════╗
:: ║         Game State Initialization          ║
:: ╚════════════════════════════════════════════╝
:NewGame
:: ═══ New Game ════════════════════════════════════════════════════════════════
:: Replay re-enters here (see :Replay): the maze is already parsed in memory, so this
:: skips the file load + intro and just re-runs all per-game state init below.

:: Global phase state — initialized per level in :StartLevel

:: Ghost pending directions (look-ahead pre-computed turns)
set "BlinkyPending="
set "PinkyPending="
set "InkyPending="
set "ClydePending="

:: Ghost modes
set "Blinky_mode=SCATTER"
set "Pinky_mode=SCATTER"
set "Inky_mode=SCATTER"
set "Clyde_mode=SCATTER"
set /a "frightenedTimer=0"
set /a "ghostsEatenThisPellet=0"

:: Deferred reversal flags
set "BlinkyReverse="
set "PinkyReverse="
set "InkyReverse="
set "ClydeReverse="

set "ghostEatScores[0]=200"
set "ghostEatScores[1]=400"
set "ghostEatScores[2]=800"
set "ghostEatScores[3]=1600"

:: Core game state
set /a "currentLevel=0"
set /a "gameStep=0"
set /a "score=0"
set "gameOver="
:: Load current high score from the board (line 1, sorted descending by hscore.bat).
:: On any miss (no file / empty / unreadable) fall back to the 10000 default.
set /a "highScore=10000"
if exist "%~dp0highscores.txt" (
    for /f "usebackq tokens=1 delims=," %%a in ("%~dp0highscores.txt") do (
        set "highScore=%%a" & goto :gotHighScore
    )
)
:gotHighScore
:: ═══ Got High Score ══════════════════════════════════════════════════════════
:: Guard: blank/non-numeric parse reverts to the default (digits-only check).
if not defined highScore set /a "highScore=10000"
for /f "delims=0123456789" %%z in ("!highScore!") do set /a "highScore=10000"

:: Pacman position and movement
set /a "pacAnim=1"
set /a "PacmanX=0"
set /a "PacmanY=0"
set /a "PacmanPrevX=0"
set /a "PacmanPrevY=0"
set "Pacman_direction=R"
set "_pc=!pacSprite[X,1]!"

:: Score popup state (glyph, position, ticks remaining)
set /a "popupTimer=0"

:: Pellet tracking
set /a "pelletsEaten=0"

:: Power pellet flashing system
set /a "powerPelletFlashState=0"
set "powerPelletFlashColor=%WHITE%"
set "oldClock="

:: Display line constants
set "PACMAN_DISPLAY_LINE=4"
set "PELLET_DISPLAY_LINE=2"

:: Lives
set /a "pacLives=PacMan[lives]"
set /a "pacLivesMax=PacMan[livesMax]"
:: Precompute the life strip once: zone width + a max-width run of glyphs to slice from
set /a "_flZone=pacLivesMax-1"
set "_lifeIcons="
for /l %%i in (1,1,%_flZone%) do set "_lifeIcons=!_lifeIcons!!PACMAN_CHAR!"
:: Extra-life award: first bonus at PacMan[extraLife], then every PacMan[extraLifeRepeat]
set /a "nextExtraLife=PacMan[extraLife]"

:: Fruit system
set "fruitActive=0"
set "fruitTimer=0"
set "fruitSpawned1=0"  
set "fruitSpawned2=0"  
set "totalFruitsEaten=0"

:: Ghost initial positions from dat — Blinky outside, Pinky/Inky/Clyde in house
set /a "BlinkyX=blinkySpawnX" & set /a "BlinkyY=blinkySpawnY"
set "BlinkyPrevX=!BlinkyX!"   & set "BlinkyPrevY=!BlinkyY!"
set "Blinky_direction=L"

set /a "PinkyX=pinkySpawnX"   & set /a "PinkyY=pinkySpawnY"
set "PinkyPrevX=!PinkyX!"     & set "PinkyPrevY=!PinkyY!"
set "Pinky_direction=U"

set /a "InkyX=inkySpawnX"     & set /a "InkyY=inkySpawnY"
set "InkyPrevX=!InkyX!"       & set "InkyPrevY=!InkyY!"
set "Inky_direction=R"

set /a "ClydeX=clydeSpawnX"   & set /a "ClydeY=clydeSpawnY"
set "ClydePrevX=!ClydeX!"     & set "ClydePrevY=!ClydeY!"
set "Clyde_direction=L"

set "BLINKYHomeX=!pinkySpawnX!" & set "BLINKYHomeY=!pinkySpawnY!"
set "PINKYHomeX=!pinkySpawnX!"  & set "PINKYHomeY=!pinkySpawnY!"
set "INKYHomeX=!inkySpawnX!"    & set "INKYHomeY=!inkySpawnY!"
set "CLYDEHomeX=!clydeSpawnX!"  & set "CLYDEHomeY=!clydeSpawnY!"

:: Per-tick output buffer — all in-tick screen writes append here ("out=!out!...")
:: and flush as ONE console write at end of tick, before the win check / input wait.
:: PacmanDeath discards the buffer (full forced redraw follows it).
set "out="

:: ╔════════════════════════════════════════════╗
:: ║               Main Game Loop               ║
:: ╚════════════════════════════════════════════╝

:gameLoop
:: ═══ Game Loop ═══════════════════════════════════════════════════════════════
if not defined GAME_INITIALIZED call :StartLevel

set "pacDeadThisTick="
set /a gameStep+=1

:: Snapshot Pacman's currently-drawn cell. If he dies this tick, MovePacman may have
:: already advanced PacmanPrev to the new tile (ghost-into-Pac path), losing the cell
:: actually on screen — PacmanDeath erases this snapshot so no stale glyph remains.
set "shownPacX=!PacmanX!" & set "shownPacY=!PacmanY!"

:: Power pellet flashing system - time-based updates
if not "%time:~6,2%"=="!oldClock!" (
    set /a powerPelletFlashState=1-powerPelletFlashState
    call :UpdatePowerPelletFlash
    set "oldClock=%time:~6,2%"
)

:: Pacman movement - only move if direction is valid (L/R/U/D)
if "!Pacman_direction!"=="U" call :TryMove 0 -1 U
if "!Pacman_direction!"=="L" call :TryMove -1 0 L
if "!Pacman_direction!"=="D" call :TryMove 0 1 D
if "!Pacman_direction!"=="R" call :TryMove 1 0 R

:: ── Timers ──────────────────────────────────────────────────────────────────
:: Global chase/scatter phase timer - always runs
if !globalPhaseTimer! GTR 0 set /a "globalPhaseTimer-=1"
if !globalPhaseTimer! EQU 0 call :AdvancePhase

:: Frightened timer
if !frightenedTimer! GTR 0 (
    set /a "frightenedTimer-=1"
    if !frightenedTimer! EQU 0 (
        if "!Blinky_mode!"=="FRIGHTENED" set "Blinky_mode=!globalPhase!"
        if "!Pinky_mode!"=="FRIGHTENED" set "Pinky_mode=!globalPhase!"
        if "!Inky_mode!"=="FRIGHTENED" set "Inky_mode=!globalPhase!"
        if "!Clyde_mode!"=="FRIGHTENED" set "Clyde_mode=!globalPhase!"
        set /a "ghostsEatenThisPellet=0"
    )
)

if !fruitActive! EQU 1 (
    set /a "fruitTimer-=1"
    if !fruitTimer! LEQ 0 (
        set "fruitActive=0"
        set "out=!out!!cellDraw[%fruitX%,%fruitY%]!"
    )
)

:: Cache Pacman's node once per tick for all ghost targeting
set "pmx=!PacmanX!" & set "pmy=!PacmanY!"
set "pacManNodeID=!coord[%pmx%,%pmy%]!"

:: Ghost house release — Pinky by time only; Inky/Clyde by pellets eaten OR time,
:: whichever comes first. Delays live in pacConfig (Ghost Configuration block).
:: releaseBase = gameStep at last RespawnGhosts, so timers restart on death/level.
if defined PinkyHeld (
    set /a "_el=gameStep-releaseBase"
    if !_el! GEQ %Pinky[timeDelay]% set "PinkyHeld="
)
if defined InkyHeld (
    set /a "_el=gameStep-releaseBase", "_pe=pelletsEaten-releasePelletBase"
    if !_pe! GEQ %Inky[pelletDelay]% set "InkyHeld="
    if !_el! GEQ %Inky[timeDelay]% set "InkyHeld="
)
if defined ClydeHeld (
    set /a "_el=gameStep-releaseBase", "_pe=pelletsEaten-releasePelletBase"
    if !_pe! GEQ %Clyde[pelletDelay]% set "ClydeHeld="
    if !_el! GEQ %Clyde[timeDelay]% set "ClydeHeld="
)

:: Ghost movement - held ghosts wait in the house
call :MoveGhost BLINKY
if not defined PinkyHeld call :MoveGhost PINKY
if not defined InkyHeld call :MoveGhost INKY
if not defined ClydeHeld call :MoveGhost CLYDE

:: EYES mode — 200% speed: second move for any ghost currently in EYES mode
:: After first move, PrevX/Y = starting position (where ghost was visually drawn).
:: After second move, PrevX/Y = intermediate position — starting position is orphaned.
:: Fix: restore starting position (current PrevX/Y) before the second move fires.
:: Restore via cellDraw is split onto top-level lines because the array index
:: needs %_x% parse-time expansion — set on the line above, used on the next.
set "_eyes="
if "!Blinky_mode!"=="EYES" set "_eyes=1" & set "_x=!BlinkyPrevX!" & set "_y=!BlinkyPrevY!"
if defined _eyes set "out=!out!!cellDraw[%_x%,%_y%]!"
if defined _eyes call :MoveGhost BLINKY
set "_eyes="
if "!Pinky_mode!"=="EYES" set "_eyes=1" & set "_x=!PinkyPrevX!" & set "_y=!PinkyPrevY!"
if defined _eyes set "out=!out!!cellDraw[%_x%,%_y%]!"
if defined _eyes call :MoveGhost PINKY
set "_eyes="
if "!Inky_mode!"=="EYES" set "_eyes=1" & set "_x=!InkyPrevX!" & set "_y=!InkyPrevY!"
if defined _eyes set "out=!out!!cellDraw[%_x%,%_y%]!"
if defined _eyes call :MoveGhost INKY
set "_eyes="
if "!Clyde_mode!"=="EYES" set "_eyes=1" & set "_x=!ClydePrevX!" & set "_y=!ClydePrevY!"
if defined _eyes set "out=!out!!cellDraw[%_x%,%_y%]!"
if defined _eyes call :MoveGhost CLYDE

:: Post-ghost-move collision check — catches ghosts that walked into Pacman
set "ghostEatScore=!ghostEatScores[%ghostsEatenThisPellet%]!"
if "!Blinky_mode!"=="FRIGHTENED" if !BlinkyX! EQU !PacmanX! if !BlinkyY! EQU !PacmanY! (
    set "popupChar=!popupGhost[%ghostsEatenThisPellet%]!" & set "popupColor=%POPUP_GHOST_COLOR%"
    set /a "popupX=PacmanX, popupY=PacmanY, popupTimer=POPUP_DURATION"
    set /a "score+=ghostEatScore" & set /a "ghostEatScore*=2" & set /a "ghostsEatenThisPellet+=1"
    set "Blinky_mode=EYES" & set "BlinkyPending="
)
if "!Pinky_mode!"=="FRIGHTENED" if !PinkyX! EQU !PacmanX! if !PinkyY! EQU !PacmanY! (
    set "popupChar=!popupGhost[%ghostsEatenThisPellet%]!" & set "popupColor=%POPUP_GHOST_COLOR%"
    set /a "popupX=PacmanX, popupY=PacmanY, popupTimer=POPUP_DURATION"
    set /a "score+=ghostEatScore" & set /a "ghostEatScore*=2" & set /a "ghostsEatenThisPellet+=1"
    set "Pinky_mode=EYES" & set "PinkyPending="
)
if "!Inky_mode!"=="FRIGHTENED" if !InkyX! EQU !PacmanX! if !InkyY! EQU !PacmanY! (
    set "popupChar=!popupGhost[%ghostsEatenThisPellet%]!" & set "popupColor=%POPUP_GHOST_COLOR%"
    set /a "popupX=PacmanX, popupY=PacmanY, popupTimer=POPUP_DURATION"
    set /a "score+=ghostEatScore" & set /a "ghostEatScore*=2" & set /a "ghostsEatenThisPellet+=1"
    set "Inky_mode=EYES" & set "InkyPending="
)
if "!Clyde_mode!"=="FRIGHTENED" if !ClydeX! EQU !PacmanX! if !ClydeY! EQU !PacmanY! (
    set "popupChar=!popupGhost[%ghostsEatenThisPellet%]!" & set "popupColor=%POPUP_GHOST_COLOR%"
    set /a "popupX=PacmanX, popupY=PacmanY, popupTimer=POPUP_DURATION"
    set /a "score+=ghostEatScore" & set /a "ghostEatScore*=2" & set /a "ghostsEatenThisPellet+=1"
    set "Clyde_mode=EYES" & set "ClydePending="
)

:: Death detection — non-FRIGHTENED, non-EYES ghost at Pacman's tile kills him
if not defined pacDeadThisTick if not "!Blinky_mode!"=="FRIGHTENED" if not "!Blinky_mode!"=="EYES" if !BlinkyX! EQU !PacmanX! if !BlinkyY! EQU !PacmanY! call :PacmanDeath
if not defined pacDeadThisTick if not "!Pinky_mode!"=="FRIGHTENED" if not "!Pinky_mode!"=="EYES" if !PinkyX! EQU !PacmanX! if !PinkyY! EQU !PacmanY! call :PacmanDeath
if not defined pacDeadThisTick if not "!Inky_mode!"=="FRIGHTENED" if not "!Inky_mode!"=="EYES" if !InkyX! EQU !PacmanX! if !InkyY! EQU !PacmanY! call :PacmanDeath
if not defined pacDeadThisTick if not "!Clyde_mode!"=="FRIGHTENED" if not "!Clyde_mode!"=="EYES" if !ClydeX! EQU !PacmanX! if !ClydeY! EQU !PacmanY! call :PacmanDeath

:: Game-over checkpoint — :PacmanDeath sets gameOver on the last life (whether triggered
:: here or from inside :MoveGhost). Bail now, before any further rendering/flush this tick.
if defined gameOver goto :GameOver

:: Extra life — award when score crosses the next threshold (skip on death tick;
:: the death sequence already redrew lives). Capped at pacLivesMax.
if not defined pacDeadThisTick if !score! GEQ !nextExtraLife! ( 
    if !pacLives! LSS !pacLivesMax! set /a "pacLives+=1" & call :DrawLives
    set /a "nextExtraLife+=PacMan[extraLifeRepeat]"
)

:: Display updates
call :DisplayGameState
call :RenderGhosts
if !fruitActive! EQU 1 (
    set /a "_rx=MAP_OFFSET_X+fruitX,_ry=MAP_OFFSET_Y+fruitY"
    set "out=!out!%ESC%[!_ry!;!_rx!H!fruitColor[%lvl%]!!fruitChar[%lvl%]!"
)

:: Score popup — drawn over everything while timer runs, cell restored on expiry
if !popupTimer! GTR 0 (
    set /a "popupTimer-=1"
    if !popupTimer! GTR 0 (
        set /a "_rx=MAP_OFFSET_X+popupX,_ry=MAP_OFFSET_Y+popupY"
        set "out=!out!%ESC%[!_ry!;!_rx!H!popupColor!!popupChar!"
    ) else (
        set "out=!out!!cellDraw[%popupX%,%popupY%]!"
    )
)

:: Flush this tick's buffered frame — single console write
<nul set /p ".=!out!"
set "out="

:: Win condition check
if !pelletsRemaining! LEQ 0 call :WinLevel

:: Input handling - change direction only
:: Key order: P=1 X=2 W=3 A=4 S=5 D=6 I=7 C=8 L=9 Q=10(default) K=11
choice /c PXWASDICLQK /t 1 /d Q /n >nul
set "inputLevel=!errorlevel!"
if !inputLevel! EQU 9 (
    if !pacLives! LSS !pacLivesMax! (
        set /a "pacLives+=1"
        call :DrawLives
    )
) else (
    if !inputLevel! EQU 6 set "Pacman_direction=R"
    if !inputLevel! EQU 5 set "Pacman_direction=D"
    if !inputLevel! EQU 4 set "Pacman_direction=L"
    if !inputLevel! EQU 3 set "Pacman_direction=U"
    if !inputLevel! EQU 2 goto :ShowBoardAndExit
    if !inputLevel! EQU 1 goto :pauseMode
    if !inputLevel! EQU 11 goto :skipLevel
)
goto :gameLoop

:pauseMode
:: ═══ Pause Mode ══════════════════════════════════════════════════════════════
<nul set /p ".=%ESC%[!PAUSE_MSG_Y!;!PAUSE_MSG_X!H%PEACH_WHITE%Paused, Press P to continue%RESET%"
choice /c P /n >nul
<nul set /p ".=%ESC%[!PAUSE_MSG_Y!;!PAUSE_MSG_X!H%ESC%[K"
goto :gameLoop

:skipLevel
:: ═══ Skip Level ══════════════════════════════════════════════════════════════
:: TEMP/DEBUG: K jumps to the next level (clears the init flag so StartLevel re-runs and
:: bumps currentLevel). Same core as :WinLevel, minus the "COMPLETE" banner. Remove before shipping.
set "GAME_INITIALIZED="
call :ResetPellets
goto :gameLoop

:WinLevel
:: ═══ Win Level ═══════════════════════════════════════════════════════════════
call :SetCursorPosition 0 30 INFO
<nul set /p ="%BRIGHT_GREEN%LEVEL !currentLevel! COMPLETE! All pellets eaten! Score: !score!"
timeout /t 2 /nobreak >nul

:: Clear the game initialized flag to trigger next level setup
set "GAME_INITIALIZED="
call :ResetPellets
goto :eof

:PacmanDeath
:: ═══ Pacman Death ════════════════════════════════════════════════════════════
:: Guard — only fires once per tick even if multiple ghosts overlap Pacman
set "pacDeadThisTick=1"

:: Discard buffered partial frame — stale positions; full forced redraw follows
set "out="
set /a "popupTimer=0"

:: ── Death animation — spin frames E041-E04D at the death tile ────────────────
:: Clear Pacman and the 4 ghosts (and active fruit) so only Pacman's spin shows;
:: a full maze redraw + RespawnGhosts follows below. Frames drawn directly with a
:: clock-based :DelayCs between them (no process spawn; timeout is whole-seconds only).
:: IMPORTANT: erase at BOTH current and Prev cells. PacmanDeath discarded this tick's
:: buffered restores, so the screen still shows last tick's (Prev) positions — and
:: death detection runs before Pacman's new draw, so his old glyph is still up too.
<nul set /p ".=!cellDraw[%shownPacX%,%shownPacY%]!!cellDraw[%PacmanX%,%PacmanY%]!!cellDraw[%PacmanPrevX%,%PacmanPrevY%]!"
<nul set /p ".=!cellDraw[%BlinkyX%,%BlinkyY%]!!cellDraw[%BlinkyPrevX%,%BlinkyPrevY%]!!cellDraw[%PinkyX%,%PinkyY%]!!cellDraw[%PinkyPrevX%,%PinkyPrevY%]!"
<nul set /p ".=!cellDraw[%InkyX%,%InkyY%]!!cellDraw[%InkyPrevX%,%InkyPrevY%]!!cellDraw[%ClydeX%,%ClydeY%]!!cellDraw[%ClydePrevX%,%ClydePrevY%]!"
if !fruitActive! EQU 1 <nul set /p ".=!cellDraw[%fruitX%,%fruitY%]!"
set /a "_dx=MAP_OFFSET_X+PacmanX,_dy=MAP_OFFSET_Y+PacmanY"
for /L %%f in (1,1,%DEATH_FRAME_COUNT%) do (
    <nul set /p ".=%ESC%[!_dy!;!_dx!H%PACMAN_COLOR%!deathSprite[%%f]!"
    call :DelayCs 11
)
:: Erase the final death frame before the respawn redraw
<nul set /p ".=!cellDraw[%PacmanX%,%PacmanY%]!"

set /a "pacLives-=1"
:: Out of lives — flag game-over and return to the loop, which bails to :GameOver at the
:: tick's death checkpoint. Returning (instead of goto-ing out of this called routine)
:: keeps the call stack balanced, so an in-process replay doesn't leak call frames.
if !pacLives! LEQ 0 set "gameOver=1"
if !pacLives! LEQ 0 goto :eof

:: Erase active fruit from screen and cancel its state
if !fruitActive! EQU 1 (
    call :SetCursorPosition !fruitX! !fruitY! MAP
    <nul set /p ="%BG_BLACK% "
    set "fruitActive=0"
    set "fruitTimer=0"
)
:: Restart phase sequence from SCATTER
set /a "globalPhaseIndex=0"
set "globalPhase=SCATTER"
set /a "globalPhaseTimer=70"

:: Update lives HUD — fruit strip stays as-is mid-level
call :DrawLives

:: Full maze redraw — also calls RespawnGhosts internally and draws READY
call :RenderMazeDisplay force

:: Hold READY then erase it before gameplay resumes
timeout /t 3 /nobreak >nul
<nul set /p ".=%ESC%[%MSG_Y%;%READY_MSG_X%H     "

:: Put Pacman back at spawn
set "Pacman_direction=X"
set "PacmanPrevX=%pacManSpawnX%"
set "PacmanPrevY=%pacManSpawnY%"
call :MovePacman %pacManSpawnX% %pacManSpawnY% X

goto :eof

:GameOver
:: ═══ Game Over ═══════════════════════════════════════════════════════════════
:: Writes GAME OVER at MSG position (Namco red RGB 252,0,0), holds 3s, then shows the board.
<nul set /p ".=%ESC%[%MSG_Y%;%GAMEOVER_MSG_X%H%ESC%[38;2;252;0;0mGAME OVER!%ESC%[0m"
timeout /t 3 /nobreak >nul

:ShowBoardAndExit
:: ═══ Show Board And Exit ═════════════════════════════════════════════════════
:: Single game-end exit: always hand the final score to hscore.bat (submit if it cracks
:: the top 10, show the board, and ask "play again?") regardless of whether the player
:: died or quit. hscore returns 10 when the player chose to replay.
cls
call "%~dp0hscore.bat" !score! play
if errorlevel 10 goto :Replay
exit

:Replay
:: ═══ Replay ══════════════════════════════════════════════════════════════════
:: Play again, in-process: restore pellets from the in-memory backup (we can't re-parse
:: the .dat from here) and clear the level flag so :StartLevel rebuilds the round, then
:: re-enter per-game init at :NewGame. Reuses the maze already in memory, skipping the
:: slow file load + intro that a full relaunch would incur.
set "GAME_INITIALIZED="
call :ResetPellets
goto :NewGame

:DelayCs
:: ═══ Delay Cs ════════════════════════════════════════════════════════════════
:: Sub-second sleep WITHOUT spawning a process — busy-waits ~%1 centiseconds (1cs=10ms)
:: by reading the wall clock, same idea as the power-pellet flash but using the
:: hundredths field. %time% = HH:MM:SS.CC; seconds at ~6,2 and centisec at ~9,2 are
:: stable positions. The 1-prefix (1!time:~6,2!-100) dodges octal errors on 08/09.
:: Works within a minute and survives one SS rollover (delays here are << 1 min).
set /a "_dStart=(1!time:~6,2!-100)*100 + (1!time:~9,2!-100)"
set /a "_dGoal=_dStart+%1"
:_DelayCsLoop
set /a "_dNow=(1!time:~6,2!-100)*100 + (1!time:~9,2!-100)"
if !_dNow! LSS !_dStart! set /a "_dNow+=6000"
if !_dNow! LSS !_dGoal! goto :_DelayCsLoop
goto :eof


:StartLevel
:: ═══ Start Level ═════════════════════════════════════════════════════════════
:: Level initialization — called once per level start

:: Advance level counter
set /a "currentLevel+=1"

:: ── Speed pattern selection ──────────────────────────────────────────────────
if !currentLevel! EQU 1 (
    set "GHOST_SPEED=%GHOST_NORMAL_L1%"
    set "GHOST_VULN_SPEED=%GHOST_VULN_L1%"
    set "GHOST_TUNNEL_SPEED=%GHOST_TUNNEL_L1%"
) else if !currentLevel! LEQ 4 (
    set "GHOST_SPEED=%GHOST_NORMAL_L2%"
    set "GHOST_VULN_SPEED=%GHOST_VULN_L2%"
    set "GHOST_TUNNEL_SPEED=%GHOST_TUNNEL_L2%"
) else (
    set "GHOST_SPEED=%GHOST_NORMAL_L5%"
    set "GHOST_VULN_SPEED=%GHOST_VULN_L5%"
    set "GHOST_TUNNEL_SPEED=%GHOST_TUNNEL_L5%"
)

:: ── Elroy thresholds for this level ─────────────────────────────────────────
set "lvl=!currentLevel!"
if !lvl! GTR %FRUIT_MAX_LEVEL% set "lvl=%FRUIT_MAX_LEVEL%"
set /a "currentElroy1Threshold=!elroy1Threshold[%lvl%]!"
set /a "currentElroy2Threshold=!elroy2Threshold[%lvl%]!"

:: ── Vulnerability duration for this level ───────────────────────────────────
set /a "currentVulnerabilityDuration=!vulnerabilityDuration[%lvl%]!"
set /a "currentFruitBonus=!fruitBonus[%lvl%]!"

:: ── Reset master phase timer to start of sequence ───────────────────────────
set /a "globalPhaseIndex=0"
set "globalPhase=SCATTER"
set /a "globalPhaseTimer=70"
set /a "popupTimer=0"

:: ── Render ──────────────────────────────────────────────────────────────────
cls
call :RenderMazeDisplay force
call :DrawFruitHistory
call :DrawHUDLabels

:: ── READY! hold then clear ───────────────────────────────────────────────────
timeout /t 3 /nobreak >nul
<nul set /p ".=%ESC%[%MSG_Y%;%READY_MSG_X%H     "

:: ── Spawn Pacman ───────────────────────────────────────────────────────────
set "Pacman_direction=X"
set "PacmanPrevX=%pacManSpawnX%"
set "PacmanPrevY=%pacManSpawnY%"
call :MovePacman %pacManSpawnX% %pacManSpawnY% X

set "GAME_INITIALIZED=1"
goto :eof


:ResetPellets
:: ═══ Reset Pellets ═══════════════════════════════════════════════════════════
:: Reset all pellets from backup copy for new level
set /a "pelletsRemaining=0"
set /a "powerPelletCount=0"

:: Restore all pellets from backup
set /a "end_x = MAP_WIDTH - 1"
set /a "end_y = MAP_HEIGHT - 1"
for /L %%x in (0,1,!end_x!) do (
    for /L %%y in (0,1,!end_y!) do (
        if defined pelletMapBackup[%%x,%%y] (
            set "pelletMap[%%x,%%y]=!pelletMapBackup[%%x,%%y]!"
            
            :: Update mazeDisplayData with pellet characters and count only actual pellets
            if "!pelletMapBackup[%%x,%%y]!"=="1" (
                set "mazeDisplayData[%%x,%%y]=%PELLET%"
                set /a "pelletsRemaining+=1"
            ) else if "!pelletMapBackup[%%x,%%y]!"=="2" (
                set "mazeDisplayData[%%x,%%y]=%POWER_PELLET%"
                set /a "pelletsRemaining+=1"
                :: Restore power pellet position tracking
                set "powerPelletX_!powerPelletCount!=%%x"
                set "powerPelletY_!powerPelletCount!=%%y"
                set /a "powerPelletSX_!powerPelletCount!=MAP_OFFSET_X+%%x"
                set /a "powerPelletSY_!powerPelletCount!=MAP_OFFSET_Y+%%y"
                set /a "powerPelletCount+=1"
            )
        )
    )
)
set /a "powerPelletMaxIndex=powerPelletCount-1"

:: Rebuild cellDraw cache — pellet chars were just restored into mazeDisplayData
call :BuildCellDrawCache

:: Reset game counters
set /a "pelletsEaten=0"
set /a "fruitActive=0"
set /a "fruitSpawned1=0"
set /a "fruitSpawned2=0"

:: Reset Pacman to spawn position
set /a "PacmanX=pacManSpawnX"
set /a "PacmanY=pacManSpawnY"
set "Pacman_direction=X"

call :RespawnGhosts

goto :eof

:: ╔════════════════════════════════════════════╗
:: ║         Power Pellet Flash System          ║
:: ╚════════════════════════════════════════════╝

:UpdatePowerPelletFlash
:: ═══ Update Power Pellet Flash ═══════════════════════════════════════════════
:: Efficient Power Pellet Flashing System
:: Time-based flashing alternates between normal/flash colors
:: Batch updates all power pellets using indexed position arrays
:: Only processes active pellets (powerPelletCount), skips removed ones
:: Set flash color based on state
if !powerPelletFlashState! equ 1 (
    set "powerPelletFlashColor=%POWER_PELLET_COLOR_FLASH%"
) else (
    set "powerPelletFlashColor=%PEACH_WHITE%"
)

:: Update all power pellet slots - skips eaten ones via if defined
if !powerPelletCount! GTR 0 (
    for /L %%i in (0,1,!powerPelletMaxIndex!) do (
        if defined powerPelletX_%%i (
            set "out=!out!%ESC%[!powerPelletSY_%%i!;!powerPelletSX_%%i!H!powerPelletFlashColor!%POWER_PELLET_GLYPH%%RESET%"
        )
    )
)
goto :eof

:RemovePowerPelletFromTracking
:: ═══ Remove Power Pellet From Tracking ═══════════════════════════════════════
:: Remove eaten power pellet from position tracking
set "targetX=%~1"
set "targetY=%~2"

:: Search all slots up to max index - skips eaten ones via if defined
if !powerPelletCount! GTR 0 (
    for /L %%i in (0,1,!powerPelletMaxIndex!) do (
        if defined powerPelletX_%%i (
            if "!powerPelletX_%%i!"=="%targetX%" if "!powerPelletY_%%i!"=="%targetY%" (
                set "powerPelletX_%%i="
                set "powerPelletY_%%i="
                goto :eof
            )
        )
    )
)
goto :eof

:: ╔════════════════════════════════════════════╗
:: ║            Rendering Functions             ║
:: ╚════════════════════════════════════════════╝

:RenderMazeDisplay
:: ═══ Render Maze Display ═════════════════════════════════════════════════════
:: Only render maze once at startup unless forced
if defined MAZE_RENDERED if not "%1"=="force" goto :eof


:: ── Per-row spectral wall gradient (built once via colorgen.bat) ─────────────
call :BuildRowGradient

:: Fast row-by-row rendering with gradient support
set /a "display_end_x=MAP_WIDTH-1"
set /a "display_end_y=MAP_HEIGHT-1"

for /L %%y in (0,1,!display_end_y!) do (
    set /a "real_y=MAP_OFFSET_Y+%%y"
    <nul set /p ".=%ESC%[!real_y!;%MAP_OFFSET_X%H"
    set "MAZE_ROW="
    
    :: Per-row spectral wall color (precomputed lookup)
    set "ROW_WALL_COLOR=!ROWCOL_%%y!"
    
    for /L %%x in (0,1,!display_end_x!) do (
        set "char=!mazeDisplayData[%%x,%%y]!"
        if defined char (
            :: Inline color logic with gradient support
            if "!char!"=="%BLANK_PATH%" (
                set "MAZE_ROW=!MAZE_ROW!%BG_BLACK% "
            ) else if "!char!"=="%PELLET%" (
                set "MAZE_ROW=!MAZE_ROW!%PEACH_WHITE%%PELLET_GLYPH%"
            ) else if "!char!"=="%BLANK_VOID%" (
                set "MAZE_ROW=!MAZE_ROW!%BG_BLACK% "
            ) else if "!char!"=="%POWER_PELLET%" (
                set "MAZE_ROW=!MAZE_ROW!%PEACH_WHITE%%POWER_PELLET_GLYPH%"
            ) else if "!char!"=="%TUNNEL%" (
                set "MAZE_ROW=!MAZE_ROW!%BG_BLACK% "
            ) else if "!char!"=="%TELEPORT%" (
                set "MAZE_ROW=!MAZE_ROW!%BG_BLACK% "
            ) else if "!char!"=="%GHOST_GATE%" (
                set "MAZE_ROW=!MAZE_ROW!%PEACH_WHITE%!char!"
            ) else (
                :: GRADIENT WALLS - Use pre-calculated row color
                set "MAZE_ROW=!MAZE_ROW!!ROW_WALL_COLOR!!char!"
            )
        )
    )
    <nul set /p ="!MAZE_ROW!"
)

set "MAZE_RENDERED=1"

:: Reset ghosts to spawn and show READY!
call :RespawnGhosts
<nul set /p ".=%ESC%[%MSG_Y%;%READY_MSG_X%H%ESC%[38;2;252;252;0mREADY%ESC%[0m"

goto :eof

:RespawnGhosts
:: ═══ Respawn Ghosts ══════════════════════════════════════════════════════════
:: Returns all 4 ghosts to dat-defined spawn positions, SCATTER mode, cleared state.
:: Called automatically by RenderMazeDisplay on every forced redraw.
set /a "BlinkyX=blinkySpawnX" & set /a "BlinkyY=blinkySpawnY"
set "BlinkyPrevX=!BlinkyX!"  & set "BlinkyPrevY=!BlinkyY!"
set "Blinky_direction=L"     & set "Blinky_mode=SCATTER" & set "BlinkyPending=" & set "BlinkyReverse="

set /a "PinkyX=pinkySpawnX"  & set /a "PinkyY=pinkySpawnY"
set "PinkyPrevX=!PinkyX!"   & set "PinkyPrevY=!PinkyY!"
set "Pinky_direction=U"      & set "Pinky_mode=SCATTER" & set "PinkyPending=" & set "PinkyReverse="

set /a "InkyX=inkySpawnX"    & set /a "InkyY=inkySpawnY"
set "InkyPrevX=!InkyX!"     & set "InkyPrevY=!InkyY!"
set "Inky_direction=R"       & set "Inky_mode=SCATTER" & set "InkyPending=" & set "InkyReverse="

set /a "ClydeX=clydeSpawnX"  & set /a "ClydeY=clydeSpawnY"
set "ClydePrevX=!ClydeX!"   & set "ClydePrevY=!ClydeY!"
set "Clyde_direction=L"      & set "Clyde_mode=SCATTER" & set "ClydePending=" & set "ClydeReverse="

:: Hold house ghosts for release timing (Blinky starts outside, never held)
:: Both clocks restart here: time since respawn AND pellets eaten since respawn
set "PinkyHeld=1" & set "InkyHeld=1" & set "ClydeHeld=1"
set /a "releaseBase=gameStep"
set /a "releasePelletBase=pelletsEaten"

set /a "frightenedTimer=0"
set /a "ghostsEatenThisPellet=0"
goto :eof

:RenderGhosts
:: ═══ Render Ghosts ═══════════════════════════════════════════════════════════
:: Restore old entity cells, then draw all entities at new positions
:: Everything appends to the per-tick out buffer — zero console writes here
set "bpx=!BlinkyPrevX!" & set "bpy=!BlinkyPrevY!"
set "out=!out!!cellDraw[%bpx%,%bpy%]!"
set "kpx=!PinkyPrevX!" & set "kpy=!PinkyPrevY!"
set "out=!out!!cellDraw[%kpx%,%kpy%]!"
set "ipx=!InkyPrevX!" & set "ipy=!InkyPrevY!"
set "out=!out!!cellDraw[%ipx%,%ipy%]!"
set "cpx=!ClydePrevX!" & set "cpy=!ClydePrevY!"
set "out=!out!!cellDraw[%cpx%,%cpy%]!"

:: Pre-compute frightened render color (flash when timer low)
set "fColor=%VULNERABLE_GHOST_COLOR%"
if !frightenedTimer! LEQ 10 if !frightenedTimer! GTR 0 (
    if !powerPelletFlashState! EQU 1 set "fColor=%VULNERABLE_FLASH_COLOR%"
)

:: Ghost anim frame for this tick — A/B glyphs alternate by gameStep parity
set /a "gfr=gameStep %% 2"
set "gFright=!ghostFright[%gfr%]!"

:: Draw all entities at new positions — font sprites, direction-aware
:: gd/gB/gE on separate lines: array index needs %gd% parse-time expansion
set /a "_rx=MAP_OFFSET_X+PacmanX,_ry=MAP_OFFSET_Y+PacmanY"
set "out=!out!%ESC%[!_ry!;!_rx!H%PACMAN_COLOR%!_pc!"
set /a "_rx=MAP_OFFSET_X+BlinkyX,_ry=MAP_OFFSET_Y+BlinkyY"
set "gd=!Blinky_direction!"
set "gB=!ghostBody[%gd%,%gfr%]!" & set "gE=!ghostEyes[%gd%]!"
set "out=!out!%ESC%[!_ry!;!_rx!H"
if "!Blinky_mode!"=="FRIGHTENED" (set "out=!out!!fColor!!gFright!") else if "!Blinky_mode!"=="EYES" (set "out=!out!%WHITE%!gE!") else (set "out=!out!%BLINKY_COLOR%!gB!")
set /a "_rx=MAP_OFFSET_X+PinkyX,_ry=MAP_OFFSET_Y+PinkyY"
set "gd=!Pinky_direction!"
if defined PinkyHeld if !gfr! EQU 0 set "gd=U"
if defined PinkyHeld if !gfr! EQU 1 set "gd=D"
set "gB=!ghostBody[%gd%,%gfr%]!" & set "gE=!ghostEyes[%gd%]!"
set "out=!out!%ESC%[!_ry!;!_rx!H"
if "!Pinky_mode!"=="FRIGHTENED" (set "out=!out!!fColor!!gFright!") else if "!Pinky_mode!"=="EYES" (set "out=!out!%WHITE%!gE!") else (set "out=!out!%PINKY_COLOR%!gB!")
set /a "_rx=MAP_OFFSET_X+InkyX,_ry=MAP_OFFSET_Y+InkyY"
set "gd=!Inky_direction!"
if defined InkyHeld if !gfr! EQU 0 set "gd=U"
if defined InkyHeld if !gfr! EQU 1 set "gd=D"
set "gB=!ghostBody[%gd%,%gfr%]!" & set "gE=!ghostEyes[%gd%]!"
set "out=!out!%ESC%[!_ry!;!_rx!H"
if "!Inky_mode!"=="FRIGHTENED" (set "out=!out!!fColor!!gFright!") else if "!Inky_mode!"=="EYES" (set "out=!out!%WHITE%!gE!") else (set "out=!out!%INKY_COLOR%!gB!")
set /a "_rx=MAP_OFFSET_X+ClydeX,_ry=MAP_OFFSET_Y+ClydeY"
set "gd=!Clyde_direction!"
if defined ClydeHeld if !gfr! EQU 0 set "gd=U"
if defined ClydeHeld if !gfr! EQU 1 set "gd=D"
set "gB=!ghostBody[%gd%,%gfr%]!" & set "gE=!ghostEyes[%gd%]!"
set "out=!out!%ESC%[!_ry!;!_rx!H"
if "!Clyde_mode!"=="FRIGHTENED" (set "out=!out!!fColor!!gFright!") else if "!Clyde_mode!"=="EYES" (set "out=!out!%WHITE%!gE!") else (set "out=!out!%CLYDE_COLOR%!gB!")
goto :eof

:: ╔════════════════════════════════════════════╗
:: ║             Utility Functions              ║
:: ╚════════════════════════════════════════════╝
:SetCursorPosition
:: ═══ Set Cursor Position ═════════════════════════════════════════════════════
set "x=%~1"
set "y=%~2" 
set "element=%~3"


if "%element%"=="MAP" (
    set /a "real_x=MAP_OFFSET_X+x"
    set /a "real_y=MAP_OFFSET_Y+y"
) else if "%element%"=="INFO" (
    set /a "real_x=INFO_OFFSET_X+x"
    set /a "real_y=INFO_OFFSET_Y+y"
) else (
    set /a "real_x=x"
    set /a "real_y=y"
)
<nul set /p ".=%ESC%[%real_y%;%real_x%H"
goto :eof

:: ╔════════════════════════════════════════════╗
:: ║            HUD & Score Display             ║
:: ╚════════════════════════════════════════════╝
:DrawFruitHistory
:: ═══ Draw Fruit History ══════════════════════════════════════════════════════
:: Draws both lives (left) and fruit history (right) on the HUD row below the maze.
call :DrawLives
call :DrawFruitIcons
goto :eof

:DrawLives
:: ═══ Draw Lives ══════════════════════════════════════════════════════════════
:: Clear the life zone, then draw spare-life glyphs (pacLives-1) sliced from the precomputed strip.
set /a "_fhy=MAP_OFFSET_Y+MAP_HEIGHT" & set /a "_flx=MAP_OFFSET_X+2"
set /a "_fli=pacLives-1"
<nul set /p ".=%ESC%[!_fhy!;!_flx!H%ESC%[!_flZone!X!PACMAN_COLOR!!_lifeIcons:~0,%_fli%!%ESC%[0m"
goto :eof

:DrawFruitIcons
:: ═══ Draw Fruit Icons ════════════════════════════════════════════════════════
:: Fruit history, right-anchored. Oldest shown level at the right edge, newer levels grow leftward.
:: Caps display at the most recent FRUIT_DISPLAY_MAX (7) levels. Levels past
:: FRUIT_MAX_LEVEL (13) clamp to the last entry (Key), so the strip fills with keys.
set /a "_fhy=MAP_OFFSET_Y+MAP_HEIGHT" & set /a "_fhx=MAP_OFFSET_X+MAP_WIDTH-3"
set /a "_fhStart=currentLevel-FRUIT_DISPLAY_MAX+1"
if !_fhStart! LSS 1 set "_fhStart=1"
for /l %%i in (!_fhStart!,1,!currentLevel!) do (
    set /a "_fi=%%i" & if !_fi! GTR %FRUIT_MAX_LEVEL% set "_fi=%FRUIT_MAX_LEVEL%"
    call :DrawFruitIcon !_fi!
    set /a "_fhx-=1"
)
goto :eof

:DrawFruitIcon
:: ═══ Draw Fruit Icon ═════════════════════════════════════════════════════════
:: One fruit glyph at the current strip cursor (_fhx,_fhy). %1 is the clamped level index;
:: passed as an arg so it percent-expands into the array name before the (single-pass)
:: delayed expansion runs — nested !fruitColor[!_fi!]! does not resolve and prints literally.
<nul set /p ".=%ESC%[!_fhy!;!_fhx!H!fruitColor[%1]!!fruitChar[%1]!%ESC%[0m"
goto :eof

:DisplayGameState
:: ═══ Display Game State ══════════════════════════════════════════════════════
:: Score value on the HUD value row. Label + (stored) high score are static (see :DrawHUDLabels).
:: No clear needed — the score only grows, so new digits overwrite old ones in place.
set "out=!out!%ESC%[%HUD_VAL_Y%;%HUD_SCORE_X%H%PEACH_WHITE%!score!%RESET%"
:: Arcade behavior: once the active score beats the stored high score, the HighScore
:: spot tracks the live score (same in-place overwrite, redrawn per frame from here on).
if !score! GTR !highScore! set "out=!out!%ESC%[%HUD_VAL_Y%;%HUD_HI_X%H%PEACH_WHITE%!score!%RESET%"
goto :eof

:DrawHUDLabels
:: ═══ Draw HUD Labels ═════════════════════════════════════════════════════════
:: Static top-HUD content — drawn once per full redraw (cls wipes rows above the maze).
:: Includes the high score value, which is currently a fixed placeholder; once it goes live,
:: move its redraw into the scoring code path so it updates only when it actually changes.
<nul set /p ".=%ESC%[%HUD_LBL_Y%;%HUD_1UP_X%H%PEACH_WHITE%1UP:%ESC%[%HUD_LBL_Y%;%HUD_HI_X%HHScore%ESC%[%HUD_VAL_Y%;%HUD_HI_X%H!highScore!%RESET%"
goto :eof


:: ╔════════════════════════════════════════════╗
:: ║              Pacman Movement               ║
:: ╚════════════════════════════════════════════╝

:TryMove
:: ═══ Try Move ════════════════════════════════════════════════════════════════
set /a "testPacmanX=PacmanX+%1"
set /a "testPacmanY=PacmanY+%2"
set "newDirection=%3"


:: Movement validation - check if target tile is valid (0-10 passable; 11-14 = ghost house, blocked)
set "targetTile=!roadMapData[%testPacmanX%,%testPacmanY%]!"

if "!targetTile!"=="" goto :eof
if !targetTile! LSS 1 goto :eof
if !targetTile! GEQ 11 goto :eof

:: TELEPORT HANDLING - Simple check for value 9
if !targetTile! EQU 9 (
    rem <nul set /p ="TELEPORT! "
    if "!newDirection!"=="L" (
        set /a "destX=MAP_WIDTH-2"  
        set "destY=%testPacmanY%"
        call :MovePacman !destX! !destY! %newDirection%
    ) else if "!newDirection!"=="R" (
        set /a "destX=1"
        set "destY=%testPacmanY%"
        call :MovePacman !destX! !destY! %newDirection%
    )
    goto :eof
)

rem <nul set /p ="VALID - MOVING!"

:: Valid move - call MovePacman to handle the actual movement
call :MovePacman %testPacmanX% %testPacmanY% %newDirection%
goto :eof

:MovePacman
:: ═══ Move Pacman ═════════════════════════════════════════════════════════════
:: Restore old position via precomputed cellDraw string (gradient baked in)
set "out=!out!!cellDraw[%PacmanPrevX%,%PacmanPrevY%]!"

:: Update to new position
set "PacmanX=%1"
set "PacmanY=%2"
set "Pacman_direction=%3"

:: CHECK FOR PELLET EATING - HYBRID SYSTEM
set "pelletValue=!pelletMap[%PacmanX%,%PacmanY%]!"
if "!pelletValue!"=="1" (
    :: Regular pellet - 10 points
    set /a "score+=10"
    set /a "pelletsEaten+=1"
    set /a "pelletsRemaining-=1"
    set "pelletMap[%PacmanX%,%PacmanY%]=0"
    set "mazeDisplayData[%PacmanX%,%PacmanY%]=%BLANK_PATH%"
    set /a "_cr=MAP_OFFSET_Y+PacmanY", "_cc=MAP_OFFSET_X+PacmanX"
    set "cellDraw[%PacmanX%,%PacmanY%]=%ESC%[!_cr!;!_cc!H%BG_BLACK% "
) else if "!pelletValue!"=="2" (
    :: Power pellet - 50 points + remove from tracking
    set /a "score+=50"
    set /a "pelletsEaten+=1"
    set /a "pelletsRemaining-=1"
    set "pelletMap[%PacmanX%,%PacmanY%]=0"
    set "mazeDisplayData[%PacmanX%,%PacmanY%]=%BLANK_PATH%"
    set /a "_cr=MAP_OFFSET_Y+PacmanY", "_cc=MAP_OFFSET_X+PacmanX"
    set "cellDraw[%PacmanX%,%PacmanY%]=%ESC%[!_cr!;!_cc!H%BG_BLACK% "
    call :RemovePowerPelletFromTracking %PacmanX% %PacmanY%
    set /a "powerPelletCount-=1"
    set /a "frightenedTimer=currentVulnerabilityDuration"
    set /a "ghostsEatenThisPellet=0"
    if !frightenedTimer! GTR 0 call :ActivateFrightened
)

:: FRUIT SYSTEM - Step 3: Spawn fruit in maze data (like pellets)
if !pelletsEaten! EQU !fruitAppearDots[1]! if !fruitSpawned1! EQU 0 (
    set "fruitActive=1"
    set "fruitTimer=!fruitDisplayTime!"
    set "fruitSpawned1=1"
    set /a "_rx=MAP_OFFSET_X+fruitX,_ry=MAP_OFFSET_Y+fruitY"
    set "out=!out!%ESC%[!_ry!;!_rx!H!fruitColor[%lvl%]!!fruitChar[%lvl%]!"
)
if !pelletsEaten! EQU !fruitAppearDots[2]! if !fruitSpawned2! EQU 0 (
    set "fruitActive=1"
    set "fruitTimer=!fruitDisplayTime!"
    set "fruitSpawned2=1"
    set /a "_rx=MAP_OFFSET_X+fruitX,_ry=MAP_OFFSET_Y+fruitY"
    set "out=!out!%ESC%[!_ry!;!_rx!H!fruitColor[%lvl%]!!fruitChar[%lvl%]!"
)


:: FRUIT SYSTEM - Step 4: Collision detection (eating fruit)
if !fruitActive! EQU 1 (
    if !PacmanX! EQU !fruitX! if !PacmanY! EQU !fruitY! (
        set /a "score+=currentFruitBonus"
        set /a "totalFruitsEaten+=1"
        set "fruitActive=0"
        set "popupChar=!popupFruit[%lvl%]!" & set "popupColor=%POPUP_FRUIT_COLOR%"
        set /a "popupX=fruitX, popupY=fruitY, popupTimer=POPUP_DURATION"
     )
)

:: Ghost eating — Pacman lands on a FRIGHTENED ghost
set "ghostEatScore=!ghostEatScores[%ghostsEatenThisPellet%]!"
if "!Blinky_mode!"=="FRIGHTENED" if !BlinkyX! EQU !PacmanX! if !BlinkyY! EQU !PacmanY! (
    set "popupChar=!popupGhost[%ghostsEatenThisPellet%]!" & set "popupColor=%POPUP_GHOST_COLOR%"
    set /a "popupX=PacmanX, popupY=PacmanY, popupTimer=POPUP_DURATION"
    set /a "score+=ghostEatScore" & set /a "ghostEatScore*=2" & set /a "ghostsEatenThisPellet+=1"
    set "Blinky_mode=EYES" & set "BlinkyPending="
)
if "!Pinky_mode!"=="FRIGHTENED" if !PinkyX! EQU !PacmanX! if !PinkyY! EQU !PacmanY! (
    set "popupChar=!popupGhost[%ghostsEatenThisPellet%]!" & set "popupColor=%POPUP_GHOST_COLOR%"
    set /a "popupX=PacmanX, popupY=PacmanY, popupTimer=POPUP_DURATION"
    set /a "score+=ghostEatScore" & set /a "ghostEatScore*=2" & set /a "ghostsEatenThisPellet+=1"
    set "Pinky_mode=EYES" & set "PinkyPending="
)
if "!Inky_mode!"=="FRIGHTENED" if !InkyX! EQU !PacmanX! if !InkyY! EQU !PacmanY! (
    set "popupChar=!popupGhost[%ghostsEatenThisPellet%]!" & set "popupColor=%POPUP_GHOST_COLOR%"
    set /a "popupX=PacmanX, popupY=PacmanY, popupTimer=POPUP_DURATION"
    set /a "score+=ghostEatScore" & set /a "ghostEatScore*=2" & set /a "ghostsEatenThisPellet+=1"
    set "Inky_mode=EYES" & set "InkyPending="
)
if "!Clyde_mode!"=="FRIGHTENED" if !ClydeX! EQU !PacmanX! if !ClydeY! EQU !PacmanY! (
    set "popupChar=!popupGhost[%ghostsEatenThisPellet%]!" & set "popupColor=%POPUP_GHOST_COLOR%"
    set /a "popupX=PacmanX, popupY=PacmanY, popupTimer=POPUP_DURATION"
    set /a "score+=ghostEatScore" & set /a "ghostEatScore*=2" & set /a "ghostsEatenThisPellet+=1"
    set "Clyde_mode=EYES" & set "ClydePending="
)

:: Death detection — Pacman walked into a non-FRIGHTENED, non-EYES ghost
if not defined pacDeadThisTick if not "!Blinky_mode!"=="FRIGHTENED" if not "!Blinky_mode!"=="EYES" if !BlinkyX! EQU !PacmanX! if !BlinkyY! EQU !PacmanY! call :PacmanDeath
if not defined pacDeadThisTick if not "!Pinky_mode!"=="FRIGHTENED" if not "!Pinky_mode!"=="EYES" if !PinkyX! EQU !PacmanX! if !PinkyY! EQU !PacmanY! call :PacmanDeath
if not defined pacDeadThisTick if not "!Inky_mode!"=="FRIGHTENED" if not "!Inky_mode!"=="EYES" if !InkyX! EQU !PacmanX! if !InkyY! EQU !PacmanY! call :PacmanDeath
if not defined pacDeadThisTick if not "!Clyde_mode!"=="FRIGHTENED" if not "!Clyde_mode!"=="EYES" if !ClydeX! EQU !PacmanX! if !ClydeY! EQU !PacmanY! call :PacmanDeath

:: Draw Pacman at new position
set /a "pacAnim=(pacAnim %% 4)+1"
call set "_pc=%%pacSprite[!Pacman_direction!,!pacAnim!]%%"
set /a "_rx=MAP_OFFSET_X+PacmanX,_ry=MAP_OFFSET_Y+PacmanY"
set "out=!out!%ESC%[!_ry!;!_rx!H%PACMAN_COLOR%!_pc!"

:: Store coordinates for next restoration
set "PacmanPrevX=%PacmanX%"
set "PacmanPrevY=%PacmanY%"
goto :eof




:: ╔════════════════════════════════════════════╗
:: ║            Unified Ghost System            ║
:: ╚════════════════════════════════════════════╝

:MoveGhost
:: ═══ Move Ghost ══════════════════════════════════════════════════════════════
:: Universal ghost movement handler with look-ahead intersection pre-computation
:: Parameter: %1 = Ghost type (BLINKY, PINKY, INKY, CLYDE)
set "ghostType=%1"

:: -- Load ghost state -------------------------------------------------------
:: Replaces a 4-way if/else string chain (up to 4 comparisons to find the right ghost).
:: Double expansion: %ghostType% resolves at parse time (e.g. BLINKY), then
:: !BLINKYX! resolves at runtime — direct lookup, no branching.
set "ghostX=!%ghostType%X!"            & set "ghostY=!%ghostType%Y!"
set "ghostDir=!%ghostType%_direction!" & set "ghostPending=!%ghostType%Pending!"
set "ghostMode=!%ghostType%_mode!"     & set "ghostReverse=!%ghostType%Reverse!"

:: ── Speed check ─────────────────────────────────────────────────────────────
:: EYES always move; all other modes check their pattern bit for this tick
set /a "speedBit=gameStep %% 12"
if not "!ghostMode!"=="EYES" (
    if "!ghostMode!"=="FRIGHTENED" (
        set "speedChar=!GHOST_VULN_SPEED:~%speedBit%,1!"
    ) else (
        call set "gsTile=%%roadMapData[!ghostX!,!ghostY!]%%"
        if "!gsTile!"=="2" (
            set "speedChar=!GHOST_TUNNEL_SPEED:~%speedBit%,1!"
        ) else (
            set "speedChar=!GHOST_SPEED:~%speedBit%,1!"
            if "%ghostType%"=="BLINKY" (
                if !pelletsRemaining! LEQ !currentElroy1Threshold! set "speedChar=!ELROY1_SPEED:~%speedBit%,1!"
                if !pelletsRemaining! LEQ !currentElroy2Threshold! set "speedChar=!ELROY2_SPEED:~%speedBit%,1!"
            )
        )
    )
    if "!speedChar!"=="0" goto :eof
)

set "oldGhostX=!ghostX!"
set "oldGhostY=!ghostY!"

:: Move one step in current direction
if "!ghostDir!"=="U" set /a "ghostY-=1"
if "!ghostDir!"=="L" set /a "ghostX-=1"
if "!ghostDir!"=="D" set /a "ghostY+=1"
if "!ghostDir!"=="R" set /a "ghostX+=1"

:: Teleport wrap
if !ghostX! LSS 0 set /a "ghostX=MAP_WIDTH-2"
if !ghostX! GEQ !MAP_WIDTH! set /a "ghostX=1"

:: Validate new tile
set "newTile=!roadMapData[%ghostX%,%ghostY%]!"
if "!newTile!"=="" goto :eof
if !newTile! EQU 0 goto :eof

:: -- Commit position --------------------------------------------------------
:: Same double-expansion write-back: %ghostType% at parse time builds the variable
:: name (e.g. BlinkyX), !ghostX! supplies the value at runtime — no if/else chain.
set "%ghostType%PrevX=!oldGhostX!" & set "%ghostType%PrevY=!oldGhostY!"
set "%ghostType%X=!ghostX!"        & set "%ghostType%Y=!ghostY!"

:: -- Apply deferred reversal if flagged (fires on first tile entry) ---------
if "!ghostReverse!"=="1" (
    call set "ghostDir=%%Opposite[!ghostDir!]%%"
    set "ghostPending="
    set "ghostReverse="
)

:: -- Handle tile just entered -----------------------------------------------
:: Intersections (3=T-junction, 4=4-way): frightened = random, else apply pending or compute
if !newTile! EQU 3 set "isIntersection=1"
if !newTile! EQU 4 set "isIntersection=1"
if defined isIntersection (
    set "isIntersection="
    if "!ghostMode!"=="FRIGHTENED" (
        call :GetFrightenedDirection !ghostX! !ghostY! !ghostDir!
        set "ghostDir=!bestDirection!"
        set "ghostPending="
    ) else if not "!ghostPending!"=="" (
        set "ghostDir=!ghostPending!"
        set "ghostPending="
    ) else (
        call :GetBestDirection !ghostX! !ghostY! %ghostType% !ghostDir!
        set "ghostDir=!bestDirection!"
    )
) else if !newTile! EQU 5 (
    if "!ghostDir!"=="L" set "ghostDir=U"
    if "!ghostDir!"=="D" set "ghostDir=R"
) else if !newTile! EQU 6 (
    if "!ghostDir!"=="L" set "ghostDir=D"
    if "!ghostDir!"=="U" set "ghostDir=R"
) else if !newTile! EQU 7 (
    if "!ghostDir!"=="R" set "ghostDir=U"
    if "!ghostDir!"=="D" set "ghostDir=L"
) else if !newTile! EQU 8 (
    if "!ghostDir!"=="U" set "ghostDir=L"
    if "!ghostDir!"=="R" set "ghostDir=D"
)



:: -- EYES in-house seek: steer toward home tile, release when arrived -------
:: Fires on ghost-house tiles 11-14 (Pinky center, Inky, unused, Clyde spots).
:: Navigation is Y-first then X: get to the right row, then slide left or right.
:: _athome flag used instead of compound "if X EQU hx if Y EQU hy" because batch
:: else-chains only attach to the last if — a compound if breaks the else chain
:: for any ghost whose X doesn't match yet (e.g. Inky/Clyde approaching center).
:: On arrival: switch mode to globalPhase so ghost resumes normal AI next tick.
if "!ghostMode!"=="EYES" if !newTile! GEQ 11 if !newTile! LEQ 14 (
    set "_athome=0"
    if !ghostX! EQU !%ghostType%HomeX! if !ghostY! EQU !%ghostType%HomeY! set "_athome=1"
    if !_athome! EQU 1 (
        set "ghostMode=!globalPhase!"
    ) else if not !ghostY! EQU !%ghostType%HomeY! ( set "ghostDir=D"
    ) else if !ghostX! LSS !%ghostType%HomeX! ( set "ghostDir=R"
    ) else ( set "ghostDir=L" )
)


:: -- Tiles 11-14: ghost house forced directions within the ghost home but not eyes mode --
if !newTile! EQU 11 if not "!ghostMode!"=="EYES" set "ghostDir=U"
if !newTile! EQU 12 if not "!ghostMode!"=="EYES" set "ghostDir=R"
if !newTile! EQU 13 if not "!ghostMode!"=="EYES" set "ghostDir=D"
if !newTile! EQU 14 if not "!ghostMode!"=="EYES" set "ghostDir=L"


:: -- Tile 10: gate node — EYES drops into house; all others pick direction normally --------
:: EYES ghosts pass straight through the gate by bumping Y+1 into the house,
:: then immediately run seek logic to set direction toward home.
:: The seek block above can't handle this first tick because newTile is still 10
:: (not 11-14), so we inline the same Y-first/X-second logic here.
:: Non-EYES modes treat tile 10 as a normal pathfinding node.
if !newTile! EQU 10 (
    if "!ghostMode!"=="EYES" (
        set /a "ghostY+=1"
        set "ghostPending="
        set "%ghostType%Y=!ghostY!"
        set "_hx=!%ghostType%HomeX!"
        set "_hy=!%ghostType%HomeY!"
        set "_athome=0"
        if !ghostX! EQU !_hx! if !ghostY! EQU !_hy! set "_athome=1"
        if !_athome! EQU 1 (
            set "ghostMode=!globalPhase!"
        ) else if not !ghostY! EQU !_hy! (
            set "ghostDir=D"
        ) else if !ghostX! GTR !_hx! (
            set "ghostDir=L"
        ) else (
            set "ghostDir=R"
        )
    ) else if "!ghostMode!"=="FRIGHTENED" (
        call :GetFrightenedDirection !ghostX! !ghostY! !ghostDir!
        set "ghostDir=!bestDirection!"
        set "ghostPending="
    ) else (
        call :GetBestDirection !ghostX! !ghostY! %ghostType% !ghostDir!
        set "ghostDir=!bestDirection!"
        set "ghostPending="
    )
)


:: -- Look-ahead: pre-compute direction for the next intersection (not in FRIGHTENED) --
set /a "aheadX=ghostX"
set /a "aheadY=ghostY"
if "!ghostDir!"=="U" set /a "aheadY-=1"
if "!ghostDir!"=="L" set /a "aheadX-=1"
if "!ghostDir!"=="D" set /a "aheadY+=1"
if "!ghostDir!"=="R" set /a "aheadX+=1"

if not "!ghostMode!"=="FRIGHTENED" if not "!ghostMode!"=="EYES" (
    set "aheadTile=!roadMapData[%aheadX%,%aheadY%]!"
    if !aheadTile! EQU 3 set "aheadIsIntersection=1"
    if !aheadTile! EQU 4 set "aheadIsIntersection=1"
    if defined aheadIsIntersection (
        set "aheadIsIntersection="
        call :GetBestDirection !aheadX! !aheadY! %ghostType% !ghostDir!
        set "ghostPending=!bestDirection!"
    )
)

:: -- Write back direction, pending, reverse flag, and mode -----------------
:: Same double-expansion pattern as load and commit — direct named variable
:: assignment, replacing a 4-way if/else chain with no branching.
set "%ghostType%_direction=!ghostDir!" & set "%ghostType%Pending=!ghostPending!"
set "%ghostType%Reverse=!ghostReverse!" & set "%ghostType%_mode=!ghostMode!"
goto :eof


:GetBestDirection
:: ═══ Get Best Direction ══════════════════════════════════════════════════════
:: Params: %1=ghostX, %2=ghostY, %3=ghostType, %4=currentDir
set /a "ghostX=%1"
set /a "ghostY=%2"
set "ghostType=%3"
set "currentDir=%4"

set "skipDir=!Opposite[%currentDir%]!"

:: Determine target — EYES homes to gate node, SCATTER uses corner, CHASE uses personality
if "!ghostMode!"=="EYES" (
    set /a "targetX=ghostGateX"
    set /a "targetY=ghostGateY-1"
) else if "!globalPhase!"=="SCATTER" (
    :: Double expansion: %ghostType% → BLINKY etc., then !BLINKY[scatterX]! looks up the corner
    set /a "targetX=!%ghostType%[scatterX]!", "targetY=!%ghostType%[scatterY]!"
) else (
    :: CHASE — personality targeting
    if "%ghostType%"=="BLINKY" (
        set /a "targetX=PacmanX", "targetY=PacmanY"
    ) else if "%ghostType%"=="PINKY" (
        if "%Pacman_direction%"=="U" (
            set /a "targetX=PacmanX", "targetY=PacmanY-4"
        ) else if "%Pacman_direction%"=="D" (
            set /a "targetX=PacmanX", "targetY=PacmanY+4"
        ) else if "%Pacman_direction%"=="L" (
            set /a "targetX=PacmanX-4", "targetY=PacmanY"
        ) else if "%Pacman_direction%"=="R" (
            set /a "targetX=PacmanX+4", "targetY=PacmanY"
        )
    ) else if "%ghostType%"=="INKY" (
        :: 2 tiles ahead of Pacman, then double the vector from Blinky
        if "%Pacman_direction%"=="U" (
            set /a "tx=PacmanX", "ty=PacmanY-2"
        ) else if "%Pacman_direction%"=="D" (
            set /a "tx=PacmanX", "ty=PacmanY+2"
        ) else if "%Pacman_direction%"=="L" (
            set /a "tx=PacmanX-2", "ty=PacmanY"
        ) else if "%Pacman_direction%"=="R" (
            set /a "tx=PacmanX+2", "ty=PacmanY"
        )
        set /a "vectorX=tx-BlinkyX", "vectorY=ty-BlinkyY"
        set /a "targetX=BlinkyX+(vectorX*2)", "targetY=BlinkyY+(vectorY*2)"
        rem No clamping — arcade Inky's target can be off-map, same as scatter targets
    ) else if "%ghostType%"=="CLYDE" (
        :: Chase when far, scatter to corner when close — only during CHASE phase
        set /a "dx=ghostX-PacmanX", "dy=ghostY-PacmanY"
        if !dx! LSS 0 set /a "dx=0-dx"
        if !dy! LSS 0 set /a "dy=0-dy"
        set /a "distanceToPacman=dx+dy"

        if !distanceToPacman! GTR %CLYDE_SCATTER_DISTANCE% (
            set /a "targetX=PacmanX", "targetY=PacmanY"
        ) else (
            set /a "targetX=!Clyde[scatterX]!", "targetY=!Clyde[scatterY]!"
        )
    )
)

:: Resolve ghost's current node ID for neighbor lookup (undefined if not on a node)
set "ghostNodeID=!coord[%ghostX%,%ghostY%]!"

:: Start directional evaluation
set "bestDirection="
set /a "bestDistance=999999"

:: Pre-filter: only call CheckDir for directions that have a neighbor node (or fallback)
if not "U"=="%skipDir%" ( set "cn=!nodeConn[%ghostNodeID%,U]!" & if not "!cn!"=="" if !cn! GEQ 1 call :CheckDir U  0 -1 )
if not "L"=="%skipDir%" ( set "cn=!nodeConn[%ghostNodeID%,L]!" & if not "!cn!"=="" if !cn! GEQ 1 call :CheckDir L -1  0 )
if not "D"=="%skipDir%" ( set "cn=!nodeConn[%ghostNodeID%,D]!" & if not "!cn!"=="" if !cn! GEQ 1 call :CheckDir D  0  1 )
if not "R"=="%skipDir%" ( set "cn=!nodeConn[%ghostNodeID%,R]!" & if not "!cn!"=="" if !cn! GEQ 1 call :CheckDir R  1  0 )
:: Fallback: if ghostNodeID is empty (between nodes) check all non-reverse directions
if "!ghostNodeID!"=="" (
    if not "U"=="%skipDir%" call :CheckDir U  0 -1
    if not "L"=="%skipDir%" call :CheckDir L -1  0
    if not "D"=="%skipDir%" call :CheckDir D  0  1
    if not "R"=="%skipDir%" call :CheckDir R  1  0
)
goto :eof

:CheckDir
:: ═══ Check Dir ═══════════════════════════════════════════════════════════════
:: Params: %1=Dir, %2=dx, %3=dy
:: Arcade-accurate: measure squared Euclidean from candidate tile (one step ahead) to true target
set "dir=%1"
set /a "cdx=%2", "cdy=%3"
if "%dir%"=="%skipDir%" goto :eof

if "!ghostNodeID!"=="" goto :CheckDirFallback

:: Legality via node graph
set "neighborNode=!nodeConn[%ghostNodeID%,%dir%]!"
if "!neighborNode!"=="" goto :eof
if "!neighborNode!"=="-1" goto :eof
if "!neighborNode!"=="0" goto :eof

:: Candidate tile = one step in this direction
set /a "candX=ghostX+cdx", "candY=ghostY+cdy"
goto :CheckDirMeasure

:CheckDirFallback
:: ═══ Check Dir Fallback ══════════════════════════════════════════════════════
set /a "candX=ghostX+cdx", "candY=ghostY+cdy"
set "cx=!candX!" & set "cy=!candY!"
call set "testTile=%%roadMapData[%cx%,%cy%]%%"
if "!testTile!"=="" goto :eof
if !testTile! LSS 1 goto :eof

:CheckDirMeasure
:: ═══ Check Dir Measure ═══════════════════════════════════════════════════════
set /a "ex=candX-targetX", "ey=candY-targetY", "dist=ex*ex+ey*ey"
if !dist! LSS !bestDistance! (
    set "bestDirection=%dir%"
    set /a "bestDistance=dist"
)
goto :eof

:AdvancePhase
:: ═══ Advance Phase ═══════════════════════════════════════════════════════════
set /a "globalPhaseIndex+=1"
if !globalPhaseIndex! GTR 7 set /a "globalPhaseIndex=7"
set "pi=!globalPhaseIndex!"
set "globalPhase=!phaseType[%pi%]!"
set /a "globalPhaseTimer=!phaseDuration[%pi%]!"
call :ReverseGhosts
goto :eof

:ReverseGhosts
:: ═══ Reverse Ghosts ══════════════════════════════════════════════════════════
:: Deferred reversal on phase change - FRIGHTENED and EYES exempt
:: Sets reverse flag; actual direction flip fires on next tile entry in MoveGhost
if not "!Blinky_mode!"=="FRIGHTENED" if not "!Blinky_mode!"=="EYES" set "BlinkyReverse=1"
if not "!Pinky_mode!"=="FRIGHTENED"  if not "!Pinky_mode!"=="EYES"  set "PinkyReverse=1"
if not "!Inky_mode!"=="FRIGHTENED"   if not "!Inky_mode!"=="EYES"   set "InkyReverse=1"
if not "!Clyde_mode!"=="FRIGHTENED"  if not "!Clyde_mode!"=="EYES"  set "ClydeReverse=1"
goto :eof

:ActivateFrightened
:: ═══ Activate Frightened ═════════════════════════════════════════════════════
:: Set CHASE/SCATTER ghosts to FRIGHTENED and mark for deferred reversal
:: Reversal applies when each ghost next enters a tile (not instantly)
if not "!Blinky_mode!"=="FRIGHTENED" if not "!Blinky_mode!"=="EYES" ( set "Blinky_mode=FRIGHTENED" & set "BlinkyReverse=1" )
if not "!Pinky_mode!"=="FRIGHTENED"  if not "!Pinky_mode!"=="EYES"  ( set "Pinky_mode=FRIGHTENED"  & set "PinkyReverse=1"  )
if not "!Inky_mode!"=="FRIGHTENED"   if not "!Inky_mode!"=="EYES"   ( set "Inky_mode=FRIGHTENED"   & set "InkyReverse=1"   )
if not "!Clyde_mode!"=="FRIGHTENED"  if not "!Clyde_mode!"=="EYES"  ( set "Clyde_mode=FRIGHTENED"  & set "ClydeReverse=1"  )
goto :eof

:GetFrightenedDirection
:: ═══ Get Frightened Direction ════════════════════════════════════════════════
:: Random direction at intersections for frightened ghosts
:: Params: %1=ghostX %2=ghostY %3=currentDir  Returns: bestDirection
set /a "ghostX=%1"
set /a "ghostY=%2"
set "currentDir=%3"
set "skipDir=!Opposite[%currentDir%]!"
set "bestDirection="

:: Pick a random starting direction order
set /a "rnd=%RANDOM% %% 4"
if !rnd! EQU 0 ( set "d1=U" & set "d2=R" & set "d3=D" & set "d4=L" )
if !rnd! EQU 1 ( set "d1=R" & set "d2=D" & set "d3=L" & set "d4=U" )
if !rnd! EQU 2 ( set "d1=D" & set "d2=L" & set "d3=U" & set "d4=R" )
if !rnd! EQU 3 ( set "d1=L" & set "d2=U" & set "d3=R" & set "d4=D" )

call :TryFDir !d1!
call :TryFDir !d2!
call :TryFDir !d3!
call :TryFDir !d4!
goto :eof

:TryFDir
:: ═══ Try F Dir ═══════════════════════════════════════════════════════════════
:: Test one direction for frightened movement - sets bestDirection if valid
if not "!bestDirection!"=="" goto :eof
set "fdir=%1"
if "!fdir!"=="!skipDir!" goto :eof
set /a "ftx=ghostX"
set /a "fty=ghostY"
if "!fdir!"=="U" set /a "fty-=1"
if "!fdir!"=="D" set /a "fty+=1"
if "!fdir!"=="L" set /a "ftx-=1"
if "!fdir!"=="R" set /a "ftx+=1"
call set "ftile=%%roadMapData[!ftx!,!fty!]%%"
if "!ftile!"=="" goto :eof
if !ftile! GEQ 1 set "bestDirection=!fdir!"
goto :eof

:SetGhostScatterCoordinates
:: ═══ Set Ghost Scatter Coordinates ═══════════════════════════════════════════
    :: Set scatter target corners per ghost from map dimensions; called once after
    :: MAP_WIDTH/MAP_HEIGHT are known. Authentic Pacman corners: Blinky top-right,
    :: Pinky top-left, Inky bottom-right, Clyde bottom-left.
    
    :: Off-map scatter targets — never reachable, ghost perpetually chases corner
    set /a "Blinky[scatterX]=MAP_WIDTH+2" & set /a "Blinky[scatterY]=-3"
    set /a "Pinky[scatterX]=-3"           & set /a "Pinky[scatterY]=-3"
    set /a "Inky[scatterX]=MAP_WIDTH+2"   & set /a "Inky[scatterY]=MAP_HEIGHT+3"
    set /a "Clyde[scatterX]=-3"           & set /a "Clyde[scatterY]=MAP_HEIGHT+3"

    echo %GREEN%Ghost scatter coordinates set:%RESET%
    echo   Blinky: %YELLOW%(!Blinky[scatterX]!,!Blinky[scatterY]!)%RESET% ^(top-right^)
    echo   Pinky:  %YELLOW%(!Pinky[scatterX]!,!Pinky[scatterY]!)%RESET% ^(top-left^)
    echo   Inky:   %YELLOW%(!Inky[scatterX]!,!Inky[scatterY]!)%RESET% ^(bottom-right^)
    echo   Clyde:  %YELLOW%(!Clyde[scatterX]!,!Clyde[scatterY]!)%RESET% ^(bottom-left^)
goto :eof

:BuildRowGradient
:: ═══ Build Row Gradient ══════════════════════════════════════════════════════
:: Per-level wall gradient via colorgen.bat (hue-wheel mode, one color per maze
:: row). Each level spans 3 major colors (90 deg); the top advances 30 deg/level
:: (1/3 of the span - so the color a third down one map becomes the next map's
:: top). L1 = green->azure (120-210); L13 (final) is red->yellow (360-420).
:: Rebuilds only when the level changes.
:: Green fallback if colorgen can't be reached, so walls are never colorless.
if "!GRADIENT_BUILT_LEVEL!"=="!currentLevel!" goto :eof
set /a "gLvl=currentLevel"
if !gLvl! LSS 1 set "gLvl=1"
if !gLvl! GTR 13 set "gLvl=13"
set /a "gA1=120+30*(gLvl-1)"
set /a "gA2=gA1+90"
:: Level 13 (final) climaxes on a warm red -> yellow gradient instead of
:: wrapping back to L1's green->azure.
if !gLvl!==13 ( set "gA1=360" & set "gA2=420" )
set "gr_i=0"
for /F "tokens=1-3" %%a in ('cmd /c ""%~dp0colorgen.bat" !gA1! !gA2! %MAP_HEIGHT% wheel cw full raw"') do (
    set "ROWCOL_!gr_i!=!ESC![38;2;%%a;%%b;%%cm"
    set /a "gr_i+=1"
)
if not defined ROWCOL_0 for /L %%r in (0,1,%MAP_HEIGHT%) do set "ROWCOL_%%r=!ESC![38;2;0;255;0m"
set "GRADIENT_BUILT_LEVEL=!currentLevel!"
goto :eof

:BuildCellDrawCache
:: ═══ Build Cell Draw Cache ═══════════════════════════════════════════════════
:: Precompute per-cell restore strings: cellDraw[x,y] = cursor move + color + char.
:: Gradient wall color is baked in per row, so a hot-path restore is one lookup +
:: one write — no per-char color/positioning work on the hot path.
:: Called once after map load, and again from ResetPellets when pellets respawn.
:: MovePacman patches single cells to blank-path when pellets are eaten.
:: Undefined maze cells get a positioned space (old " " fallback behavior).
call :BuildRowGradient
set /a "cd_endX=MAP_WIDTH-1"
set /a "cd_endY=MAP_HEIGHT-1"
for /L %%y in (0,1,!cd_endY!) do (
    set /a "cd_row=MAP_OFFSET_Y+%%y"
    set "cd_wall=!ROWCOL_%%y!"
    for /L %%x in (0,1,!cd_endX!) do (
        set /a "cd_col=MAP_OFFSET_X+%%x"
        set "cd_pos=%ESC%[!cd_row!;!cd_col!H"
        set "cd_char=!mazeDisplayData[%%x,%%y]!"
        if not defined cd_char (
            set "cellDraw[%%x,%%y]=!cd_pos!%BG_BLACK% "
        ) else if "!cd_char!"=="%BLANK_PATH%" (
            set "cellDraw[%%x,%%y]=!cd_pos!%BG_BLACK% "
        ) else if "!cd_char!"=="%PELLET%" (
            set "cellDraw[%%x,%%y]=!cd_pos!%PEACH_WHITE%%PELLET_GLYPH%"
        ) else if "!cd_char!"=="%BLANK_VOID%" (
            set "cellDraw[%%x,%%y]=!cd_pos!%BG_BLACK% "
        ) else if "!cd_char!"=="%POWER_PELLET%" (
            set "cellDraw[%%x,%%y]=!cd_pos!%PEACH_WHITE%%POWER_PELLET_GLYPH%"
        ) else if "!cd_char!"=="%TUNNEL%" (
            set "cellDraw[%%x,%%y]=!cd_pos!%BG_BLACK% "
        ) else if "!cd_char!"=="%TELEPORT%" (
            set "cellDraw[%%x,%%y]=!cd_pos!%BG_BLACK% "
        ) else if "!cd_char!"=="%GHOST_GATE%" (
            set "cellDraw[%%x,%%y]=!cd_pos!%PEACH_WHITE%%GHOST_GATE%"
        ) else (
            set "cellDraw[%%x,%%y]=!cd_pos!!cd_wall!!cd_char!"
        )
    )
)
goto :eof
