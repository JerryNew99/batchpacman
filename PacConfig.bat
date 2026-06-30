@echo off
:: ╔════════════════════════════════════════════╗
:: ║               PacConfig.bat                ║
:: ║         Configuration & Constants          ║
:: ║          Updated: 2025-07-17 v2.2          ║
:: ╚════════════════════════════════════════════╝
:: Configuration module for Pacman AI prototype
:: Sets up all constants, colors, display positions, and console settings
:: Called by main game file and map generator to initialize environment
::
:: IMPORTANT: No setlocal commands in this file to allow variable transfer!

:: ╔════════════════════════════════════════════╗
:: ║             Map Configuration              ║
:: ╚════════════════════════════════════════════╝
:: Map dimensions are auto-detected by the map generator and loaded from .dat files
::
:: Flow: 1. NewPacGenO.bat reads ASCII map and auto-detects MAP_WIDTH/MAP_HEIGHT
::       2. Generator writes dimensions to .dat file as: # MAP_WIDTH=35, # MAP_HEIGHT=27
::       3. NewPacRunN.bat reads these values during data loading
::       4. PacConfig.bat is called after dimensions are already loaded
::
:: MAP_WIDTH and MAP_HEIGHT are guaranteed to be defined when this config loads

:: ╔════════════════════════════════════════════╗
:: ║               Console Setup                ║
:: ╚════════════════════════════════════════════╝
:: Set console to optimal size for game display
mode con: cols=120 lines=43

:: Map display offsets — INFO_OFFSET_X/Y recalculated in NewPacRunO.bat after MAP_WIDTH loads
:: MAP_OFFSET_Y must be >=3: the HUD uses two rows above the maze (labels at Y-2, values
:: at Y-1), so Y=2 would put labels on row 0 (terminal clamps to row 1) and collide them
:: with the value row. Y=3 keeps both HUD rows distinct.
set /a MAP_OFFSET_X=2
set /a MAP_OFFSET_Y=3

:: Map generator specific offsets - AI navigation grid positioned to right of visual layout
set /a MAZEMAP_OFFSET_X=MAP_OFFSET_X+MAP_WIDTH+3
set /a MAZEMAP_OFFSET_Y=MAP_OFFSET_Y
set /a STATUS_OFFSET_X=MAP_OFFSET_X
set /a STATUS_OFFSET_Y=2
set /a PROGRESS_OFFSET_X=MAP_OFFSET_X
set /a PROGRESS_OFFSET_Y=MAP_OFFSET_Y+MAP_HEIGHT+2

:: ╔════════════════════════════════════════════╗
:: ║              ANSI Color Setup              ║
:: ╚════════════════════════════════════════════╝
:: Define ESC character for ANSI - Improved method
for /F %%a in ('echo prompt $E ^| cmd') do set "ESC=%%a"

:: Basic colors
set "BLACK=%ESC%[30m"
set "RED=%ESC%[31m"
set "GREEN=%ESC%[32m"
set "YELLOW=%ESC%[33m"
set "BLUE=%ESC%[34m"
set "PURPLE=%ESC%[35m"
set "MAGENTA=%ESC%[35m"
set "CYAN=%ESC%[36m"
set "GRAY=%ESC%[90m"
set "WHITE=%ESC%[97m"
set "BRIGHT_RED=%ESC%[91m"
set "BRIGHT_GREEN=%ESC%[92m"
set "BRIGHT_YELLOW=%ESC%[93m"
set "RESET=%ESC%[0m"
set "ORANGE1=%ESC%[38;5;202m"
set "ORANGE2=%ESC%[38;2;255;120;0m"
set "MESSAGE_COLOR=%ESC%[38;2;128;128;0m"               :: On-maze messages (e.g. PAUSED) — 50%% yellow, less distracting

:: Entity-specific colors (RGB for better accuracy)
set "PACMAN_COLOR=%ESC%[38;2;255;255;0m"                 :: Bright yellow — SINGLE SOURCE for Pacman color (PacMan[color] mirrors this)
set "BLINKY_COLOR=%ESC%[38;2;255;0;0m"      :: Red (yours is perfect)
set "PINKY_COLOR=%ESC%[38;2;255;184;255m"   :: Slightly brighter pink
set "INKY_COLOR=%ESC%[38;2;0;255;255m"      :: Cyan (yours is perfect)
set "CLYDE_COLOR=%ESC%[38;2;255;184;82m"    :: More authentic orange

:: Direction-based colors for debugging
set "UP_COLOR=%BRIGHT_YELLOW%"
set "DOWN_COLOR=%BRIGHT_RED%"
set "LEFT_COLOR=%BRIGHT_GREEN%"
set "RIGHT_COLOR=%BLUE%"

:: ╔════════════════════════════════════════════╗
:: ║          Game Element Definitions          ║
:: ╚════════════════════════════════════════════╝
:: Game elements used during actual gameplay
:: WALL_COLOR_* gradient defined in NewPacRunO.bat (overrides this file — set there, not here)
:: maze color if used :
:: Authentic maze blue
::set "MAZE_BLUE=%ESC%[38;2;0;0;222m"

:: Frightened ghost blue
::set "FRIGHTENED_COLOR=%ESC%[38;2;33;33;255m"

:: Ghost eye pupil blue
::set "EYE_BLUE=%ESC%[38;2;33;33;255m"

:: Ghost house door / gate
::set "GHOST_DOOR_COLOR=%ESC%[38;2;255;184;174m"









:: PELLET / POWER_PELLET are the DATA chars as stored in pacMap02.dat — used in
:: comparisons against loaded maze data. Do not change without regenerating the dat.
:: The *_GLYPH versions are the BatchPac 8x8 font sprites actually drawn on screen.
set "PELLET=·"
set "PELLET_GLYPH="
:: peach-white #FFB8AE — single source for the dots, power pellets, ghost gate, and UI message text (e.g. HIGH SCORES header)
set "PEACH_WHITE=%ESC%[38;2;255;184;174m"

:: Authentic Pacman Power Pellet Colors
set "POWER_PELLET=○"
set "POWER_PELLET_GLYPH="
set "POWER_PELLET_COLOR_FLASH=%ESC%[38;2;255;255;255m"                :: white - flash off-frame (peach on-frame uses PEACH_WHITE)

set "BLANK_PATH=+"
set "BLANK_PATH_COLOR=%ESC%[38;2;0;0;0m"
:: IMPORTANT: Never use spaces in maze display - use visible characters with black color for alignment
set "BLANK_VOID=-"
set "BLANK_VOID_COLOR=%ESC%[38;2;0;0;0m"      :: True black (256-color)

set "TUNNEL=t"
set "TUNNEL_COLOR=%ESC%[38;2;0;0;0m"

set "TELEPORT=T"
set "TELEPORT_COLOR=%ESC%[38;2;0;0;0m"

set "GHOST_GATE=─"

set "VULNERABLE_GHOST_COLOR=%ESC%[38;2;33;33;255m"
set "VULNERABLE_GHOST_EYES=%ESC%[38;2;255;255;255m"
set "VULNERABLE_FLASH_COLOR=%ESC%[38;2;255;255;255m"

:: Spawn point markers for map design
set "PACMAN_SPAWN=P"
set "FRUIT_SPAWN=F"

:: Optional colors for spawn point visualization during map generation
set "PACMAN_SPAWN_COLOR=%PACMAN_COLOR%"    :: Same as Pacman yellow
set "FRUIT_SPAWN_COLOR=%ESC%[38;2;255;0;0m"     :: Red for fruit

:: ╔════════════════════════════════════════════╗
:: ║        Movement Pattern Definitions        ║
:: ╚════════════════════════════════════════════╝
:: 12-digit binary movement patterns (1=move, 0=skip)
:: Distributed zeros for smooth movement, always starting with 1

:: Pacman Movement Patterns
set "PACMAN_NORMAL=111111111111"

:: Ghost Normal Speed Patterns (by level)
set "GHOST_NORMAL_L1=111011101110"      & REM 75% - Level 1
set "GHOST_NORMAL_L2=111110111110"      & REM 83% - Levels 2-4 
set "GHOST_NORMAL_L5=111111111110"      & REM 92% - Levels 5+

:: Ghost Vulnerable Speed Patterns (by level)
set "GHOST_VULN_L1=101010101010"        & REM 50% - Level 1
set "GHOST_VULN_L2=110101101101"        & REM 58% - Levels 2-4
set "GHOST_VULN_L5=110110110110"        & REM 67% - Levels 5+

:: Ghost Tunnel Speed (level-dependent)
:: 12-bit granularity: 5/12=42% is closest to 40-45%; 6/12=50% is exact
set "GHOST_TUNNEL_L1=101001001001"      & REM 42% (~40%) - Level 1
set "GHOST_TUNNEL_L2=101001001001"      & REM 42% (~45%) - Levels 2-4 (12-bit limit)
set "GHOST_TUNNEL_L5=110011001100"      & REM 50% - Levels 5+


:: Cruise Elroy Speed Patterns
set "ELROY1_SPEED=111110111110"         & REM 83% - Elroy Mode 1
set "ELROY2_SPEED=110110110110"         & REM 67% - Elroy Mode 2


:: ╔════════════════════════════════════════════╗
:: ║               Game Constants               ║
:: ╚════════════════════════════════════════════╝
:: Direction reversal lookup
set "Opposite[U]=D"
set "Opposite[D]=U"
set "Opposite[L]=R"
set "Opposite[R]=L"

:: Entity characters — PACMAN_CHAR is the lives-row icon (BatchPac 8x8 U+E040)
set "PACMAN_CHAR="
set "BLINKY_CHAR=B"
set "PINKY_CHAR=K"
set "INKY_CHAR=I"
set "CLYDE_CHAR=C"

:: Tile type constants (from roadmap.dat / PacMazeGen.bat bitsumLookup)
set "TILE_WALL=0"
set "TILE_PATH=1"            :: Straight corridor (any direction)
set "TILE_TUNNEL=2"          :: Tunnel slow zone
set "TILE_T_JUNCTION=3"      :: T-junction (3-way intersection)
set "TILE_CROSS=4"           :: 4-way intersection
set "TILE_CORNER_UR=5"       :: Corner: Up+Right
set "TILE_CORNER_RD=6"       :: Corner: Right+Down
set "TILE_CORNER_UL=7"       :: Corner: Up+Left
set "TILE_CORNER_DL=8"       :: Corner: Down+Left
set "TILE_TELEPORT=9"        :: Teleport zone
set "TILE_GATE_NODE=10"      :: Node above ghost gate (exit node)
:: Tiles 11-14: ghost house forced directions — handled in NewPacRunO.bat movement block

:: Ghost behavior constants
set "CLYDE_SCATTER_DISTANCE=8"
set "PINKY_AMBUSH_DISTANCE=4"
set "INKY_LOOKAHEAD_DISTANCE=2"

:: Game timing (milliseconds)
set "GAME_SPEED_NORMAL=1000"
set "GAME_SPEED_FAST=500"
set "GAME_SPEED_DEBUG=2000"

:: ╔════════════════════════════════════════════╗
:: ║            Fruit Configuration             ║
:: ╚════════════════════════════════════════════╝
:: Fruit data for bonus scoring and timing
:: fruitChar = BatchPac 8x8 font sprites U+E022-E029 (cherry strawberry orange apple melon galaxian bell key)
set "fruitChar[0]=F"     & set "fruitColor[0]=%ESC%[38;2;0;255;0m"   & set /a fruitBonus[0]=0     & set "fruitName[0]=SpawnSpot"
set "fruitChar[1]="     & set "fruitColor[1]=%ESC%[38;2;255;0;0m"   & set /a fruitBonus[1]=100   & set "fruitName[1]=Cherry"
set "fruitChar[2]="     & set "fruitColor[2]=%ESC%[38;2;255;80;130m"   & set /a fruitBonus[2]=300   & set "fruitName[2]=Strawberry"
set "fruitChar[3]="     & set "fruitColor[3]=%ESC%[38;2;255;151;0m"   & set /a fruitBonus[3]=500   & set "fruitName[3]=Orange"
set "fruitChar[4]="     & set "fruitColor[4]=%ESC%[38;2;255;151;0m"   & set /a fruitBonus[4]=500   & set "fruitName[4]=Orange"
set "fruitChar[5]="     & set "fruitColor[5]=%ESC%[38;2;255;0;0m"   & set /a fruitBonus[5]=700   & set "fruitName[5]=Apple"
set "fruitChar[6]="     & set "fruitColor[6]=%ESC%[38;2;255;0;0m"   & set /a fruitBonus[6]=700   & set "fruitName[6]=Apple"
set "fruitChar[7]="     & set "fruitColor[7]=%ESC%[38;2;0;255;0m"   & set /a fruitBonus[7]=1000  & set "fruitName[7]=Melon"
set "fruitChar[8]="     & set "fruitColor[8]=%ESC%[38;2;0;255;0m"   & set /a fruitBonus[8]=1000  & set "fruitName[8]=Melon"
set "fruitChar[9]="     & set "fruitColor[9]=%ESC%[38;2;33;33;255m"   & set /a fruitBonus[9]=2000  & set "fruitName[9]=Galaxian"
set "fruitChar[10]="    & set "fruitColor[10]=%ESC%[38;2;33;33;255m"  & set /a fruitBonus[10]=2000 & set "fruitName[10]=Galaxian"
set "fruitChar[11]="    & set "fruitColor[11]=%ESC%[38;2;255;255;0m"  & set /a fruitBonus[11]=3000 & set "fruitName[11]=Bell"
set "fruitChar[12]="    & set "fruitColor[12]=%ESC%[38;2;255;255;0m"  & set /a fruitBonus[12]=3000 & set "fruitName[12]=Bell"
set "fruitChar[13]="    & set "fruitColor[13]=%ESC%[38;2;255;184;82m"  & set /a fruitBonus[13]=5000 & set "fruitName[13]=Key"

:: ╔════════════════════════════════════════════╗
:: ║            Ghost Configuration             ║
:: ╚════════════════════════════════════════════╝
:: Define individual ghost arrays - spawnX/spawnY calculated at runtime
set "Blinky[char]=B"   & set "Blinky[speed]=100" & set "Blinky[pelletDelay]=0"  & set "Blinky[timeDelay]=0"
set "Pinky[char]=P"    & set "Pinky[speed]=100" & set "Pinky[pelletDelay]=0"  & set "Pinky[timeDelay]=4"
set "Inky[char]=I"     & set "Inky[speed]=100"  & set "Inky[pelletDelay]=30"  & set "Inky[timeDelay]=17"
set "Clyde[char]=C"    & set "Clyde[speed]=100" & set "Clyde[pelletDelay]=60" & set "Clyde[timeDelay]=32"


:: ╔════════════════════════════════════════════╗
:: ║           Pacman Configuration            ║
:: ╚════════════════════════════════════════════╝
:: Pacman player data - authentic arcade settings
set "PacMan[char]=P"       & REM Pacman character representation
set "PacMan[color]=%PACMAN_COLOR%"  & REM mirror of PACMAN_COLOR (single source, line ~68) — used by PacMazeGen spawn marker
set "PacMan[speed]=100"    & REM Same initial speed as ghosts
set /a "PacMan[lives]=3"   & REM Standard starting lives
set /a "PacMan[livesMax]=5"       & REM Maximum lives cap (including current)
set /a "PacMan[extraLife]=10000"  & REM Score for first bonus life
set /a "PacMan[extraLifeRepeat]=50000"  & REM Extra life every 50,000 after first
set /a "FRUIT_DISPLAY_MAX=7"      & REM Max fruit icons shown in HUD row
set /a "FRUIT_MAX_LEVEL=13"       & REM Last defined fruit/level entry (Key); higher levels reuse it

:: Pacman sprite animation — BatchPac 8x8 font sprites U+E000-E00F
:: 4 frames per direction: closed / half / wide / half; advance pacAnim mod 4 each tick
:: Direction X = idle at spawn: closed-mouth frame for all anim positions
set "pacSprite[U,1]=" & set "pacSprite[U,2]=" & set "pacSprite[U,3]=" & set "pacSprite[U,4]="
set "pacSprite[D,1]=" & set "pacSprite[D,2]=" & set "pacSprite[D,3]=" & set "pacSprite[D,4]="
set "pacSprite[L,1]=" & set "pacSprite[L,2]=" & set "pacSprite[L,3]=" & set "pacSprite[L,4]="
set "pacSprite[R,1]=" & set "pacSprite[R,2]=" & set "pacSprite[R,3]=" & set "pacSprite[R,4]="
set "pacSprite[X,1]=" & set "pacSprite[X,2]=" & set "pacSprite[X,3]=" & set "pacSprite[X,4]="

:: ╔════════════════════════════════════════════╗
:: ║     Font Sprite Glyphs (BatchPac 8x8)      ║
:: ╚════════════════════════════════════════════╝
:: Ghost body U+E010-E017: per direction, 2 alternating anim frames (0/1)
set "ghostBody[R,0]=" & set "ghostBody[R,1]="
set "ghostBody[L,0]=" & set "ghostBody[L,1]="
set "ghostBody[U,0]=" & set "ghostBody[U,1]="
set "ghostBody[D,0]=" & set "ghostBody[D,1]="
:: Frightened U+E018/E019 (white end-of-fright flash = ANSI color swap, same glyphs)
set "ghostFright[0]=" & set "ghostFright[1]="
:: Eyes (EYES mode) U+E01C-E01F by direction
set "ghostEyes[R]=" & set "ghostEyes[L]=" & set "ghostEyes[U]=" & set "ghostEyes[D]="

:: Score popups — ghost chain U+E030-E033 (200/400/800/1600, indexed by ghostsEatenThisPellet)
set "popupGhost[0]=" & set "popupGhost[1]=" & set "popupGhost[2]=" & set "popupGhost[3]="
:: Fruit popups U+E034-E03B by level (matches fruitBonus values)
set "popupFruit[1]="  & set "popupFruit[2]="
set "popupFruit[3]="  & set "popupFruit[4]="
set "popupFruit[5]="  & set "popupFruit[6]="
set "popupFruit[7]="  & set "popupFruit[8]="
set "popupFruit[9]="  & set "popupFruit[10]="
set "popupFruit[11]=" & set "popupFruit[12]="
set "popupFruit[13]="  
:: Arcade popup colors: cyan for ghost scores, pink for fruit scores
set "POPUP_GHOST_COLOR=%ESC%[38;2;0;255;255m"
set "POPUP_FRUIT_COLOR=%ESC%[38;2;255;184;255m"
:: Ticks a popup stays on screen (drawn POPUP_DURATION-1 ticks, then cell restored)
set /a "POPUP_DURATION=3"

:: Pacman death animation U+E041-E04D (13 frames, played on death before respawn)
set /a "DEATH_FRAME_COUNT=13"
set "deathSprite[1]="
set "deathSprite[2]="
set "deathSprite[3]="
set "deathSprite[4]="
set "deathSprite[5]="
set "deathSprite[6]="
set "deathSprite[7]="
set "deathSprite[8]="
set "deathSprite[9]="
set "deathSprite[10]="
set "deathSprite[11]="
set "deathSprite[12]="
set "deathSprite[13]="

:: ╔════════════════════════════════════════════╗
:: ║          Vulnerability Durations           ║
:: ╚════════════════════════════════════════════╝
:: Ghost vulnerability duration - SCALED FOR BATCH TIMING
:: NOTE: Authentic arcade timers SCALED by movement ratio for fairness:
::   - Arcade: 6 seconds × 10 moves/sec = ~60 movement opportunities
::   - Batch: 60 seconds × 1 move/sec = ~60 movement opportunities
::   - Result: Same strategic value, different real-world time
set /a "vulnerabilityDuration[1]=60"  & REM Level 1: 60 seconds (was 6)
set /a "vulnerabilityDuration[2]=50"  & REM Level 2: 50 seconds (was 5)  
set /a "vulnerabilityDuration[3]=40"  & REM Level 3: 40 seconds (was 4)
set /a "vulnerabilityDuration[4]=30"  & REM Level 4: 30 seconds (was 3)
set /a "vulnerabilityDuration[5]=20"  & REM Level 5: 20 seconds (was 2)
set /a "vulnerabilityDuration[6]=50"  & REM Level 6: 50 seconds (was 5, jumps back up!)
set /a "vulnerabilityDuration[7]=20"  & REM Level 7: 20 seconds (was 2)
set /a "vulnerabilityDuration[8]=20"  & REM Level 8: 20 seconds (was 2)
set /a "vulnerabilityDuration[9]=10"  & REM Level 9: 10 seconds (was 1)
set /a "vulnerabilityDuration[10]=50" & REM Level 10: 50 seconds (was 5, jumps up again!)
set /a "vulnerabilityDuration[11]=20" & REM Level 11: 20 seconds (was 2)
set /a "vulnerabilityDuration[12]=10" & REM Level 12: 10 seconds (was 1)
set /a "vulnerabilityDuration[13]=10" & REM Level 13: 10 seconds (was 1)
set /a "vulnerabilityDuration[14]=30" & REM Level 14: 30 seconds (was 3, random increase)
set /a "vulnerabilityDuration[15]=10" & REM Level 15: 10 seconds (was 1)
set /a "vulnerabilityDuration[16]=10" & REM Level 16: 10 seconds (was 1)
set /a "vulnerabilityDuration[17]=0"  & REM Level 17+: 0 seconds (no vulnerability)

:: ╔════════════════════════════════════════════╗
:: ║        Chase/Scatter Phase Sequence        ║
:: ╚════════════════════════════════════════════╝
:: Scaled x10 from arcade: Scatter 70 → Chase 200 → Scatter 70 → Chase 200 → Scatter 50 → Chase 200 → Scatter 50 → Chase ∞
set "phaseType[0]=SCATTER"  & set /a "phaseDuration[0]=70"
set "phaseType[1]=CHASE"    & set /a "phaseDuration[1]=200"
set "phaseType[2]=SCATTER"  & set /a "phaseDuration[2]=70"
set "phaseType[3]=CHASE"    & set /a "phaseDuration[3]=200"
set "phaseType[4]=SCATTER"  & set /a "phaseDuration[4]=50"
set "phaseType[5]=CHASE"    & set /a "phaseDuration[5]=200"
set "phaseType[6]=SCATTER"  & set /a "phaseDuration[6]=50"
set "phaseType[7]=CHASE"    & set /a "phaseDuration[7]=0"

:: ╔════════════════════════════════════════════╗
:: ║          Cruise Elroy Thresholds          ║
:: ╚════════════════════════════════════════════╝
:: Cruise Elroy activation thresholds - authentic arcade pattern
:: Elroy 1 activates when pellet count drops to these levels:
set /a "elroy1Threshold[1]=20"   & REM Level 1: 20 dots remaining
set /a "elroy1Threshold[2]=30"   & REM Level 2: 30 dots remaining  
set /a "elroy1Threshold[3]=40"   & REM Level 3: 40 dots remaining
set /a "elroy1Threshold[4]=40"   & REM Level 4: 40 dots remaining
set /a "elroy1Threshold[5]=40"   & REM Level 5: 40 dots remaining
set /a "elroy1Threshold[6]=50"   & REM Level 6: 50 dots remaining
set /a "elroy1Threshold[7]=50"   & REM Level 7: 50 dots remaining
set /a "elroy1Threshold[8]=50"   & REM Level 8: 50 dots remaining
set /a "elroy1Threshold[9]=60"   & REM Level 9: 60 dots remaining
set /a "elroy1Threshold[10]=60"  & REM Level 10: 60 dots remaining
set /a "elroy1Threshold[11]=60"  & REM Level 11: 60 dots remaining
set /a "elroy1Threshold[12]=80"  & REM Level 12: 80 dots remaining
set /a "elroy1Threshold[13]=80"  & REM Level 13+: 80 dots remaining

:: Elroy 2 activates when pellet count drops to half of Elroy 1 threshold:
set /a "elroy2Threshold[1]=10"   & REM Level 1: 10 dots remaining
set /a "elroy2Threshold[2]=15"   & REM Level 2: 15 dots remaining  
set /a "elroy2Threshold[3]=20"   & REM Level 3: 20 dots remaining
set /a "elroy2Threshold[4]=20"   & REM Level 4: 20 dots remaining
set /a "elroy2Threshold[5]=20"   & REM Level 5: 20 dots remaining
set /a "elroy2Threshold[6]=25"   & REM Level 6: 25 dots remaining
set /a "elroy2Threshold[7]=25"   & REM Level 7: 25 dots remaining
set /a "elroy2Threshold[8]=25"   & REM Level 8: 25 dots remaining
set /a "elroy2Threshold[9]=30"   & REM Level 9: 30 dots remaining
set /a "elroy2Threshold[10]=30"  & REM Level 10: 30 dots remaining
set /a "elroy2Threshold[11]=30"  & REM Level 11: 30 dots remaining
set /a "elroy2Threshold[12]=40"  & REM Level 12: 40 dots remaining
set /a "elroy2Threshold[13]=40"  & REM Level 13+: 40 dots remaining

:: ╔════════════════════════════════════════════╗
:: ║             Fruit Timing Data              ║
:: ╚════════════════════════════════════════════╝
:: Fruit timing data - SCALED FOR BATCH TIMING
:: NOTE: Authentic arcade fruit appears for ~10 seconds = ~100 movement opportunities
:: Batch equivalent: 100 seconds for same strategic window
:: Pattern: Fruit appears twice per level at specific dot counts
set /a "fruitAppearDots[1]=70"    & REM 1st fruit spawns after 70 dots eaten
set /a "fruitAppearDots[2]=170"   & REM 2nd fruit spawns after 170 dots eaten
set /a "fruitDisappearDots[1]=70" & REM (unused placeholder)
set /a "fruitDisappearDots[2]=170"& REM (unused placeholder)
set /a "fruitDisplayTime=100"      & REM 100 seconds display time (was ~10 arcade seconds)

:: ╔════════════════════════════════════════════╗
:: ║            Version Information             ║
:: ╚════════════════════════════════════════════╝
set "GAME_VERSION=4.1"
set "GAME_TITLE=PAC-MAN AI CONCEPT"
set "GAME_SUBTITLE=All Four Ghosts Pathfinding Demo"
set "CONFIG_MODULE=PacConfig.bat v2.2"

:: ╔════════════════════════════════════════════╗
:: ║                 Validation                 ║
:: ╚════════════════════════════════════════════╝
:: Verify all critical variables are set
:: Note: MAP_WIDTH and MAP_HEIGHT may be overridden by map generator
set "CONFIG_ERROR="

if not defined ESC set "CONFIG_ERROR=ANSI escape character not set"
if not defined MAP_OFFSET_X set "CONFIG_ERROR=Display offsets not calculated"

if defined CONFIG_ERROR (
    echo ERROR in %CONFIG_MODULE%: %CONFIG_ERROR%
    exit /b 1
)

:: ╔════════════════════════════════════════════╗
:: ║            Success Confirmation           ║
:: ╚════════════════════════════════════════════╝
:: Configuration loaded silently - no output messages
:: echo %GREEN%Configuration loaded successfully%RESET%
:: echo %GRAY%- Map: %MAP_WIDTH%x%MAP_HEIGHT% - Console: 120x43 - Colors: %ESC%[32mEnabled%RESET%%GRAY%%RESET%
:: echo %GRAY%- Module: %CONFIG_MODULE%%RESET%

:: Signal successful configuration
set "PACMAN_CONFIG_LOADED=1"
goto :eof

:: ╔════════════════════════════════════════════╗
:: ║              Helper Functions              ║
:: ╚════════════════════════════════════════════╝
:: Note: These functions are available but should be called from main program

:ShowConfig
:: ═══ Show Config ═════════════════════════════════════════════════════════════
:: Display current configuration for debugging
echo.
echo === CONFIGURATION STATUS ===
if defined MAP_WIDTH if defined MAP_HEIGHT (
    echo Map Dimensions: %MAP_WIDTH% x %MAP_HEIGHT% ^(may be auto-detected^)
) else (
    echo Map Dimensions: Not yet determined
)
echo Map Offset: (%MAP_OFFSET_X%, %MAP_OFFSET_Y%)
echo Info Offset: (%INFO_OFFSET_X%, %INFO_OFFSET_Y%)
echo.
echo Entity Characters:
echo Pacman: %YELLOW%%PACMAN_CHAR%%RESET%
echo Blinky: %BLINKY_COLOR%%BLINKY_CHAR%%RESET%
echo Pinky: %PINKY_COLOR%%PINKY_CHAR%%RESET%
echo Inky: %INKY_COLOR%%INKY_CHAR%%RESET%
echo Clyde: %CLYDE_COLOR%%CLYDE_CHAR%%RESET%
echo.
echo Display Lines:
echo Pacman: %PACMAN_DISPLAY_LINE%
echo Blinky: %BLINKY_DISPLAY_LINE%
echo Stats: %STATS_DISPLAY_LINE%
echo Error: %ERROR_DISPLAY_LINE%
echo.
echo Fruit Configuration Sample:
echo Level 1: %fruitColor[1]%%fruitChar[1]%%RESET% %fruitName[1]% (%fruitBonus[1]% points)
echo Level 5: %fruitColor[5]%%fruitChar[5]%%RESET% %fruitName[5]% (%fruitBonus[5]% points)
echo Level 13: %fruitColor[13]%%fruitChar[13]%%RESET% %fruitName[13]% (%fruitBonus[13]% points)
echo.
echo Movement Pattern Sample:
echo Pacman Normal: %PACMAN_NORMAL%
echo Ghost Normal L1: %GHOST_NORMAL_L1%
echo Ghost Vulnerable L1: %GHOST_VULN_L1%
echo =========================
echo.
goto :eof

:ValidateConfig
:: ═══ Validate Config ═════════════════════════════════════════════════════════
:: Verify configuration is properly loaded
if not defined PACMAN_CONFIG_LOADED (
    echo ERROR: Configuration not loaded! Call PacConfig.bat first.
    exit /b 1
)
goto :eof