@echo off
:: ╔════════════════════════════════════════════╗
:: ║                pacConfig.bat               ║
:: ║          Configuration & Constants         ║
:: ║              Updated: 2025-07-17 v2.2      ║
:: ╚════════════════════════════════════════════╝
:: Configuration module for Pac-Man AI prototype
:: Sets up all constants, colors, display positions, and console settings
:: Called by main game file and map generator to initialize environment
:: 
:: IMPORTANT: No setlocal commands in this file to allow variable transfer!

:: ╔════════════════════════════════════════════╗
:: ║              Map Configuration             ║
:: ╚════════════════════════════════════════════╝
:: Map dimensions are auto-detected by the map generator and loaded from .dat files
:: 
:: Flow: 1. NewPacGenO.bat reads ASCII map and auto-detects MAP_WIDTH/MAP_HEIGHT
::       2. Generator writes dimensions to .dat file as: # MAP_WIDTH=35, # MAP_HEIGHT=27  
::       3. NewPacRunI.bat reads these values during data loading
::       4. pacConfig.bat is called after dimensions are already loaded
::
:: MAP_WIDTH and MAP_HEIGHT are guaranteed to be defined when this config loads

:: ╔════════════════════════════════════════════╗
:: ║              Console Setup                 ║
:: ╚════════════════════════════════════════════╝
:: Set console to optimal size for game display
mode con: cols=120 lines=43

:: Setup centered display offsets - center both displays on 120-column screen
:: Total width needed: MAP_WIDTH + 3 (gap) + MAP_WIDTH = ~73 characters
:: Center position: (120 - 73) / 2 = ~23
set /a MAP_OFFSET_X=2
set /a MAP_OFFSET_Y=10
set /a INFO_OFFSET_X=MAP_OFFSET_X+MAP_WIDTH+2
set /a INFO_OFFSET_Y=MAP_OFFSET_Y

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

:: Entity-specific colors (RGB for better accuracy)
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
:: ║           Game Element Definitions         ║
:: ╚════════════════════════════════════════════╝
:: Game elements used during actual gameplay  
set "WALL_COLOR=%ESC%[38;2;0;0;255m"     :: Authentic Pac-Man bright electric blue

:: ╔════════════════════════════════════════════╗
:: ║         GRADIENT WALL COLOR SYSTEM        ║
:: ╚════════════════════════════════════════════╝

:: Sophisticated gradient - more violet at bottom
:: Monochromatic gradient: Yellow → Green → Blue → Indigo → Violet
:: Blue centered at zone 5, spanning from 1 beyond green (yellow) to 1 beyond violet

set "WALL_COLOR_TOP=%ESC%[38;2;255;255;0m"       :: 580nm - Yellow 
set "WALL_COLOR_MID1=%ESC%[38;2;174;255;0m"      :: ~555nm - Yellow-Green transition  
set "WALL_COLOR_MID2=%ESC%[38;2;94;255;0m"       :: 530nm - Green
set "WALL_COLOR_MID3=%ESC%[38;2;47;212;127m"     :: ~500nm - Green-Blue transition
set "WALL_COLOR_MID4=%ESC%[38;2;0;169;255m"      :: 470nm - Blue (CENTER)
set "WALL_COLOR_MID5=%ESC%[38;2;0;107;255m"      :: ~460nm - Blue-Indigo transition
set "WALL_COLOR_MID6=%ESC%[38;2;0;70;255m"       :: 450nm - Indigo
set "WALL_COLOR_MID7=%ESC%[38;2;65;35;218m"      :: ~425nm - Indigo-Violet transition
set "WALL_COLOR_BOTTOM=%ESC%[38;2;131;0;181m"    :: 400nm - Violet

set "PELLET=·"
set "PELLET_COLOR=%ESC%[93m"

:: Authentic Pac-Man Power Pellet Colors
set "POWER_PELLET=○"
set "POWER_PELLET_COLOR_NORMAL=%ESC%[38;2;222;161;133m"  
set "POWER_PELLET_COLOR_FLASH=%ESC%[38;2;255;255;255m"   

set "BLANK_PATH=+"
set "BLANK_PATH_COLOR=%ESC%[38;5;238m"
:: IMPORTANT: Never use spaces in maze display - use visible characters with black color for alignment
set "BLANK_VOID=-"
set "BLANK_VOID_COLOR=%ESC%[38;5;0m"      :: True black (256-color)

set "TUNNEL=t"
set "TUNNEL_COLOR=%ESC%[38;5;141m"
set "dimTunnel=%ESC%[38;5;97m"

set "TELEPORT=T"
set "TELEPORT_COLOR=%ESC%[38;5;165m"
set "dimTeleport=%ESC%[38;5;96m"

set "GHOST_GATE=─"
set "GHOST_GATE_COLOR=%WHITE%"

set "VULNERABLE_GHOST_COLOR=%ESC%[38;2;33;33;222m"
set "VULNERABLE_GHOST_EYES=%ESC%[97m"
set "VULNERABLE_FLASH_COLOR=%ESC%[97m"

:: Spawn point markers for map design
set "PACMAN_SPAWN=P"
set "FRUIT_SPAWN=F"

:: Optional colors for spawn point visualization during map generation  
set "PACMAN_SPAWN_COLOR=%ESC%[93m"    :: Same as Pac-Man yellow
set "FRUIT_SPAWN_COLOR=%ESC%[31m"     :: Red for fruit

:: ╔════════════════════════════════════════════╗
:: ║           Movement Pattern Definitions     ║
:: ╚════════════════════════════════════════════╝
:: 12-digit binary movement patterns (1=move, 0=skip)
:: Distributed zeros for smooth movement, always starting with 1

:: Pac-Man Movement Patterns
set "PACMAN_NORMAL=111111111111"

:: Ghost Normal Speed Patterns (by level)
set "GHOST_NORMAL_L1=111011101110"      & REM 75% - Level 1
set "GHOST_NORMAL_L2=111110111110"      & REM 83% - Levels 2-4 
set "GHOST_NORMAL_L5=111111111110"      & REM 92% - Levels 5+

:: Ghost Vulnerable Speed Patterns (by level)
set "GHOST_VULN_L1=101010101010"        & REM 50% - Level 1
set "GHOST_VULN_L2=110101101101"        & REM 58% - Levels 2-4
set "GHOST_VULN_L5=110110110110"        & REM 67% - Levels 5+

:: Ghost Tunnel Speed Patterns (by level)
set "GHOST_TUNNEL_L1=101001001001"      & REM 42% - Level 1
set "GHOST_TUNNEL_L2=111110000000"      & REM 50% - Levels 2-4
set "GHOST_TUNNEL_L5=111111000000"      & REM 50% - Levels 5+

:: Cruise Elroy Speed Patterns
set "ELROY1_SPEED=111110111110"         & REM 83% - Elroy Mode 1
set "ELROY2_SPEED=110110110110"         & REM 67% - Elroy Mode 2

:: ╔════════════════════════════════════════════╗
:: ║           Display Line Positions          ║
:: ╚════════════════════════════════════════════╝
:: Calculate all display line positions for consistent layout
:: Entity status displays (each ghost now takes 3 lines: main + movement + decision)
set /a PACMAN_DISPLAY_LINE=INFO_OFFSET_Y
set /a BLINKY_DISPLAY_LINE=INFO_OFFSET_Y+1
set /a PINKY_DISPLAY_LINE=INFO_OFFSET_Y+4  
set /a INKY_DISPLAY_LINE=INFO_OFFSET_Y+7
set /a CLYDE_DISPLAY_LINE=INFO_OFFSET_Y+10

:: Status and error displays  
set /a STATS_DISPLAY_LINE=INFO_OFFSET_Y+14
set /a ERROR_DISPLAY_LINE=INFO_OFFSET_Y+16

:: ╔════════════════════════════════════════════╗
:: ║              Game Constants                ║
:: ╚════════════════════════════════════════════╝
:: Entity characters (ASCII only for compatibility)
set "PACMAN_CHAR=P"
set "BLINKY_CHAR=B"
set "PINKY_CHAR=K"
set "INKY_CHAR=I"
set "CLYDE_CHAR=C"

:: Tile type constants (from roadmap.dat)
set "TILE_WALL=0"
set "TILE_CORRIDOR=1"
set "TILE_PELLET=2"
set "TILE_INTERSECTION=3"
set "TILE_INTERSECTION_ALT=4"
set "TILE_TURN_UL=5"    :: Upper-left turn
set "TILE_TURN_UR=6"    :: Upper-right turn  
set "TILE_TURN_DL=7"    :: Down-left turn
set "TILE_TURN_DR=8"    :: Down-right turn
set "TILE_TUNNEL=9"     :: Wrap-around tunnel

:: Ghost behavior constants
set "CLYDE_SCATTER_DISTANCE=8"
set "PINKY_AMBUSH_DISTANCE=4"
set "INKY_LOOKAHEAD_DISTANCE=2"

:: Game timing (milliseconds)
set "GAME_SPEED_NORMAL=1000"
set "GAME_SPEED_FAST=500"
set "GAME_SPEED_DEBUG=2000"

:: ╔════════════════════════════════════════════╗
:: ║              Fruit Configuration           ║
:: ╚════════════════════════════════════════════╝
:: Fruit data for bonus scoring and timing
set "fruitChar[0]=F"     & set "fruitColor[0]=%ESC%[92m"   & set /a fruitBonus[0]=0     & set "fruitName[0]=SpawnSpot"
set "fruitChar[1]=C"     & set "fruitColor[1]=%ESC%[31m"   & set /a fruitBonus[1]=100   & set "fruitName[1]=Cherry"
set "fruitChar[2]=S"     & set "fruitColor[2]=%ESC%[91m"   & set /a fruitBonus[2]=300   & set "fruitName[2]=Strawberry"
set "fruitChar[3]=O"     & set "fruitColor[3]=%ESC%[33m"   & set /a fruitBonus[3]=500   & set "fruitName[3]=Orange"
set "fruitChar[4]=O"     & set "fruitColor[4]=%ESC%[33m"   & set /a fruitBonus[4]=500   & set "fruitName[4]=Orange"
set "fruitChar[5]=A"     & set "fruitColor[5]=%ESC%[31m"   & set /a fruitBonus[5]=700   & set "fruitName[5]=Apple"
set "fruitChar[6]=A"     & set "fruitColor[6]=%ESC%[31m"   & set /a fruitBonus[6]=700   & set "fruitName[6]=Apple"
set "fruitChar[7]=M"     & set "fruitColor[7]=%ESC%[92m"   & set /a fruitBonus[7]=1000  & set "fruitName[7]=Melon"
set "fruitChar[8]=M"     & set "fruitColor[8]=%ESC%[92m"   & set /a fruitBonus[8]=1000  & set "fruitName[8]=Melon"
set "fruitChar[9]=G"     & set "fruitColor[9]=%ESC%[34m"   & set /a fruitBonus[9]=2000  & set "fruitName[9]=Galaxian"
set "fruitChar[10]=G"    & set "fruitColor[10]=%ESC%[34m"  & set /a fruitBonus[10]=2000 & set "fruitName[10]=Galaxian"
set "fruitChar[11]=B"    & set "fruitColor[11]=%ESC%[93m"  & set /a fruitBonus[11]=3000 & set "fruitName[11]=Bell"
set "fruitChar[12]=B"    & set "fruitColor[12]=%ESC%[93m"  & set /a fruitBonus[12]=3000 & set "fruitName[12]=Bell"
set "fruitChar[13]=K"    & set "fruitColor[13]=%ESC%[93m"  & set /a fruitBonus[13]=5000 & set "fruitName[13]=Key"

:: ╔════════════════════════════════════════════╗
:: ║              Ghost Configuration           ║
:: ╚════════════════════════════════════════════╝
:: Define individual ghost arrays - spawnX/spawnY calculated at runtime
set "Blinky[char]=B"   & set "Blinky[color]=%ESC%[38;2;255;0;0m"     & set "Blinky[speed]=100" & set "Blinky[pelletDelay]=0"  & set "Blinky[timeDelay]=0"
set "Pinky[char]=P"    & set "Pinky[color]=%ESC%[38;2;255;184;255m"  & set "Pinky[speed]=100" & set "Pinky[pelletDelay]=0"  & set "Pinky[timeDelay]=4"
set "Inky[char]=I"     & set "Inky[color]=%ESC%[38;2;0;255;255m"      & set "Inky[speed]=100" & set "Inky[pelletDelay]=30" & set "Inky[timeDelay]=17"
set "Clyde[char]=C"    & set "Clyde[color]=%ESC%[38;2;255;184;82m"    & set "Clyde[speed]=100" & set "Clyde[pelletDelay]=60" & set "Clyde[timeDelay]=32"

:: ╔════════════════════════════════════════════╗
:: ║              Pac-Man Configuration         ║
:: ╚════════════════════════════════════════════╝
:: Pac-Man player data - authentic arcade settings
set "PacMan[char]=P"       & REM Pac-Man character representation
set "PacMan[color]=%ESC%[93m"  & REM Bright yellow (classic Pac-Man color)
set "PacMan[speed]=100"    & REM Same initial speed as ghosts
set /a "PacMan[lives]=3"   & REM Standard starting lives
set /a "PacMan[extraLife]=10000"  & REM Score for first bonus life
set /a "PacMan[extraLifeRepeat]=50000"  & REM Extra life every 50,000 after first

:: ╔════════════════════════════════════════════╗
:: ║              Vulnerability Durations       ║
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
:: ║              Cruise Elroy Thresholds      ║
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
:: ║              Fruit Timing Data             ║
:: ╚════════════════════════════════════════════╝
:: Fruit timing data - SCALED FOR BATCH TIMING
:: NOTE: Authentic arcade fruit appears for ~10 seconds = ~100 movement opportunities
:: Batch equivalent: 100 seconds for same strategic window
:: Pattern: Fruit appears twice per level at specific dot counts
set /a "fruitAppearDots[1]=17"    & REM Level 1: 1st fruit when 170 dots eaten
set /a "fruitAppearDots[2]=17"    & REM Level 2+: 1st fruit when 170 dots eaten
set /a "fruitDisappearDots[1]=7"  & REM Level 1: 2nd fruit when 70 dots remain  
set /a "fruitDisappearDots[2]=7"  & REM Level 2+: 2nd fruit when 70 dots remain
set /a "fruitDisplayTime=100"      & REM 100 seconds display time (was ~10 arcade seconds)

:: ╔════════════════════════════════════════════╗
:: ║              Version Information           ║
:: ╚════════════════════════════════════════════╝
set "GAME_VERSION=4.1"
set "GAME_TITLE=PAC-MAN AI CONCEPT"
set "GAME_SUBTITLE=All Four Ghosts Pathfinding Demo"
set "CONFIG_MODULE=pacConfig.bat v2.2"

:: ╔════════════════════════════════════════════╗
:: ║              Validation                    ║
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
:: ║              Success Confirmation         ║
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
echo Pac-Man Normal: %PACMAN_NORMAL%
echo Ghost Normal L1: %GHOST_NORMAL_L1%
echo Ghost Vulnerable L1: %GHOST_VULN_L1%
echo =========================
echo.
goto :eof

:ValidateConfig
:: Verify configuration is properly loaded
if not defined PACMAN_CONFIG_LOADED (
    echo ERROR: Configuration not loaded! Call pacConfig.bat first.
    exit /b 1
)
goto :eof