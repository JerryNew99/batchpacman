@echo off
chcp 65001 >nul
setlocal EnableDelayedExpansion

:: Hide cursor for cleaner display
<nul set /p "=%ESC%[?25l"

:: Set background to authentic Pac-Man black
<nul set /p "=%ESC%[40m"     ; Black background
<nul set /p "=%ESC%[2J"      ; Clear screen with black background

:: ╔════════════════════════════════════════════╗
:: ║       STEP 7: MAJOR DATA UPDATE           ║
:: ║     Building on Our Previous Work          ║
:: ╚════════════════════════════════════════════╝
:: 
:: IMPORTANT CONTEXT:
:: This is NOT copying "example code" from others - this is OUR code that we
:: built together in previous sessions. NewPacCaller.bat represents our 
:: previous collaborative work on the Pac-Man AI engine.
::
:: WHAT THIS UPDATE IS:
:: - Major refactor focused on DATA LOADING and STRUCTURE improvements
:: - Building incrementally on proven systems we already developed
:: - Preserving our working game loop, movement, and display systems
:: - Temporarily removing ghost AI to focus on data foundation
:: - NOT starting from scratch - evolving our existing codebase
::
:: WHY WE'RE REFERENCING NEWPACCALLER:
:: - It contains our proven working movement system (TryMove/MovePacman) 
:: - It has our debugged display positioning (SetCursorPosition, offsets)
:: - It has our working game loop structure and input handling
:: - It represents lessons learned and bugs already fixed
:: - We understand WHY each piece works because we built it together
::
:: CURRENT FOCUS:
:: - Safe, robust data loading from pacMap02.dat
:: - Clean separation of maze display vs. movement logic  
:: - Foundation for adding back our ghost AI systems
:: - Maintaining our established code patterns and conventions
:: - GRADIENT WALL SYSTEM for stunning visual effects
::
:: DEBUGGING PRINCIPLES (STOP BEING STUPID):
:: - NO BANDAID FIXES - solve root causes, not symptoms
:: - NO LAZY GUESSING - trace actual execution flow and variable states
:: - NO STUPID ASSUMPTIONS - verify what variables are actually defined/undefined
:: - "Missing operand" errors following Pac-Man = arithmetic problem in Pac-Man operations
:: - Find the EXACT line/function where arithmetic fails, don't guess at random fixes
:: - Use proper debugging: add echo statements to trace variable values
:: - Fix the ROOT CAUSE, not the symptom
:: ╔════════════════════════════════════════════╗
:: ║              CODING STYLE GUIDE            ║
:: ╚════════════════════════════════════════════╝
:: 
:: DESIGN PHILOSOPHY: Clean, Simple, Functional
:: 
:: CORE PRINCIPLES:
:: - MINIMAL CODE: Do exactly what's needed, nothing more
:: - USE CONFIG DATA: Never hardcode values that exist in pacConfig.bat
:: - SIMPLE SOLUTIONS: If it looks complex, there's probably a simpler way
:: - NO DEBUG GARBAGE: Remove debug output from working code
:: - LEVERAGE EXISTING SYSTEMS: Use established functions and patterns
:: - USER-FOCUSED: Features should be useful to the player, not the programmer
:: - CLEAN COMMENTS: Explain purpose, not implementation details
:: 
:: EXAMPLES OF GOOD CODE:
::   call :SetCursorPosition !fruitX! !fruitY! MAP
::   <nul set /p ="!fruitColor[1]!!fruitChar[1]!"
::   
:: AVOID:
:: - Multiple variable expansions in one line
:: - Complex debug output during gameplay  
:: - Hardcoded values when config exists
:: - Over-engineering simple problems
:: - Restoration code when movement handles it naturally
:: 
:: WHEN IN DOUBT: Follow the pellet eating pattern - it's simple and works.
::
call pacConfig.bat
if errorlevel 1 (
    echo ERROR: Could not load configuration
    pause
    exit /b 1
)

:: Monochromatic spectral gradient: Green → Blue → Indigo → Violet
:: 9 zones using 24-bit RGB - corrected for true spectral colors
set "WALL_COLOR_TOP=%ESC%[38;2;0;255;0m"         :: Zone 1 - Pure Green (530nm)
set "WALL_COLOR_MID1=%ESC%[38;2;0;230;95m"       :: Zone 2 - Green-Blue transition
set "WALL_COLOR_MID2=%ESC%[38;2;0;200;150m"      :: Zone 3 - Green-Blue transition  
set "WALL_COLOR_MID3=%ESC%[38;2;0;140;220m"      :: Zone 4 - Blue transition
set "WALL_COLOR_MID4=%ESC%[38;2;0;70;255m"       :: Zone 5 - True Blue (450nm) - CENTER
set "WALL_COLOR_MID5=%ESC%[38;2;30;50;230m"      :: Zone 6 - Blue-Indigo transition
set "WALL_COLOR_MID6=%ESC%[38;2;75;0;130m"       :: Zone 7 - Indigo (430nm)
set "WALL_COLOR_MID7=%ESC%[38;2;95;0;140m"       :: Zone 8 - True Violet transition
set "WALL_COLOR_BOTTOM=%ESC%[38;2;111;0;161m"    :: Zone 9 - True Violet (400nm)

echo %BRIGHT_YELLOW%PAC-MAN ENGINE - Step 7: Power Pellet System + Gradient Walls + PINKY
echo %GRAY%════════════════════════════════════════════════════════════════════════════════════════════════════════════════════
echo.

if not exist "pacMap02.dat" (
    echo %RED%ERROR: pacMap02.dat not found! Run NewPacGenM.bat first.
    pause
    exit /b 1
)

:: ╔════════════════════════════════════════════╗
:: ║          SAFE Data Loading                 ║
:: ╚════════════════════════════════════════════╝

echo %CYAN%Loading compatible data from pacMap02.dat...

:: Initialize variables - will be overridden by metadata
set "currentSection="
set /a "MAP_WIDTH=0"
set /a "MAP_HEIGHT=0"
set /a "pelletsRemaining=0"
set /a "powerPelletCount=0"
set /a "pacManSpawnX=0"
set /a "pacManSpawnY=0"
set /a "ghostGateX=17"
set /a "ghostGateY=11"
set /a "fruitX=0"
set /a "fruitY=0"

:: SAFE loading with metadata parsing and proper pellet handling
for /F "usebackq delims=" %%A in ("pacMap02.dat") do (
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
    
    :: Process data sections (original logic)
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
        ) else if "!line!"=="[NODE_MAP_DATA]" (
            set "currentSection=NODE_MAP_DATA"
            echo %CYAN%  Loading node map data...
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
            :: SAFE processing with all sections handled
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
                    )
                )
            ) else if "!currentSection!"=="NODE_MAP_DATA" (
                for /F "tokens=1,2,3 delims=," %%X in ("!line!") do (
                    if not "%%X"=="" if not "%%Y"=="" if not "%%Z"=="" (
                        set "nodeMap[%%X,%%Y]=%%Z"
                    )
                )
            ) else if "!currentSection!"=="NODE_CONNECTIONS" (
                for /F "tokens=1,2,3 delims=," %%A in ("!line!") do (
                    if not "%%A"=="" if not "%%B"=="" if not "%%C"=="" (
                        set "nodeId=%%A"
                        set "direction=%%B"
                        set "connectedNode=%%C"
                        
                        set "currentCount=!nodeValidCount[%nodeId%]!"
                        if not defined currentCount set "currentCount=0"
                        set /a currentCount+=1
                        
                        set "nodeConn[%%A,!currentCount!]=%%B"
                        set "nodeConnNode[%%A,!currentCount!]=%%C"
                        set "nodeValidCount[%%A]=!currentCount!"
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
						) else if "%%A"=="FRUIT_SPAWN" (
							set /a "fruitX=%%B"
							set /a "fruitY=%%C"
							)
					)
				)
            ) else if "!currentSection!"=="PELLETS" (
                :: Hybrid pellet loading - unified storage + power pellet position tracking + backup copy
                for /F "tokens=1,2,3 delims=," %%A in ("!line!") do (
                    if not "%%A"=="" if not "%%B"=="" if not "%%C"=="" (
                        set "pelletMap[%%A,%%B]=%%C"
                        set "pelletMapBackup[%%A,%%B]=%%C"  & :: Backup copy for level resets
                        set /a "pelletsRemaining+=1"
                        
                        :: If this is a power pellet (value=2), also store position for flashing
                        if "%%C"=="2" (
                            set "powerPelletX_!powerPelletCount!=%%A"
                            set "powerPelletY_!powerPelletCount!=%%B"
                            set /a "powerPelletCount+=1"
                        )
                    )
                )
            ) else if "!currentSection!"=="POWER_PELLETS" (
                :: SAFE power pellet processing - just count them  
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
)

echo %GREEN%Data loaded successfully! Map: !MAP_WIDTH! x !MAP_HEIGHT! - Pellets: !pelletsRemaining! - Power: !powerPelletCount!

:: Store initial counts for level resets
set /a "initialPelletCount=!pelletsRemaining!"
set /a "initialPowerPelletCount=!powerPelletCount!"

:: Recalculate display offsets now that MAP_WIDTH and MAP_HEIGHT are loaded
set /a INFO_OFFSET_X=MAP_OFFSET_X+MAP_WIDTH+2
set /a INFO_OFFSET_Y=MAP_OFFSET_Y

:: Set ghost scatter coordinates now that dimensions are known
call :SetGhostScatterCoordinates

echo.
echo DEBUG: About to continue to game initialization...
pause

:: ╔════════════════════════════════════════════╗
:: ║         Game State Initialization         ║
:: ╚════════════════════════════════════════════╝

:: Core game state
set /a "currentLevel=0"
set /a "gameStep=0"
set /a "score=0"

:: Pac-Man position and movement
set /a "PacmanX=0"
set /a "PacmanY=0"
set /a "PacmanPrevX=0"
set /a "PacmanPrevY=0"
set "Pacman_direction=R"

:: Pellet tracking
set /a "pelletsEaten=0"

:: Power pellet flashing system
set /a "powerPelletFlashState=0"
set "powerPelletFlashColor=%WHITE%"
set "oldClock="

:: Fruit system
set "fruitActive=0"
set "fruitTimer=0"
set "fruitSpawned1=0"  
set "fruitSpawned2=0"  
set "totalFruitsEaten=0"

:: Blinky (Speedy) ghost state - USE SAME AI AS NODES
set /a "BlinkyX=ghostGateX"
set /a "BlinkyY=ghostGateY-1"

:: Use the SAME smart AI for initialization - CORRECT PARAMETERS
call :GetBestDirection !BlinkyX! !BlinkyY! BLINKY U
set "Blinky_direction=!bestDirection!"
set "BlinkyNode=0"

:: Pinky (Ambusher) ghost state - LAUNCH WITH BLINKY SYSTEM
set /a "PinkyX=ghostGateX+1"
set /a "PinkyY=ghostGateY-1"

:: Use the SAME smart AI for initialization - CORRECT PARAMETERS
call :GetBestDirection !PinkyX! !PinkyY! PINKY U
set "Pinky_direction=!bestDirection!"
set "PinkyNode=0"

:: Inky (Bashful) ghost state - Complex targeting system
set /a "InkyX=ghostGateX+2"
set /a "InkyY=ghostGateY-1"

:: Use the SAME smart AI for initialization
call :GetBestDirection !InkyX! !InkyY! INKY U
set "Inky_direction=!bestDirection!"
set "InkyNode=0"

:: Clyde (Pokey) ghost state - Distance-based targeting system
set /a "ClydeX=ghostGateX+3"
set /a "ClydeY=ghostGateY-1"

:: Use the SAME smart AI for initialization
call :GetBestDirection !ClydeX! !ClydeY! CLYDE U
set "Clyde_direction=!bestDirection!"
set "ClydeNode=0"

:: ╔════════════════════════════════════════════╗
:: ║              Main Game Loop               ║
:: ╚════════════════════════════════════════════╝

:gameLoop
:: Initial setup (only once)
if not defined GAME_INITIALIZED (
    cls
    call :DrawTitle
    
    :: Increment level (normally reached after level completion)
    set /a "currentLevel+=1"
    if !currentLevel! GTR 13 set /a "currentLevel=13"
    
    call :RenderMazeDisplay force
    
    :: Initialize Pacman in stationary state - X means "not moving"
    set "Pacman_direction=X"
    
    :: Spawn Pacman using neutral direction  
    set "PacmanPrevX=%pacManSpawnX%"
    set "PacmanPrevY=%pacManSpawnY%"
    call :MovePacman %pacManSpawnX% %pacManSpawnY% X
    
    set "GAME_INITIALIZED=1"
)

set /a gameStep+=1

:: Power pellet flashing system - time-based updates
if not "%time:~6,2%"=="!oldClock!" (
    set /a powerPelletFlashState=1-powerPelletFlashState
    call :UpdatePowerPelletFlash
    set "oldClock=%time:~6,2%"
)

:: Pac-Man movement - only move if direction is valid (L/R/U/D)
if "!Pacman_direction!"=="L" call :TryMove -1 0 L
if "!Pacman_direction!"=="R" call :TryMove 1 0 R  
if "!Pacman_direction!"=="U" call :TryMove 0 -1 U
if "!Pacman_direction!"=="D" call :TryMove 0 1 D

:: Ghost movement - All three ghosts active now
call :MoveBlinky
call :MovePinky
call :MoveInky
call :MoveClyde

:: Display updates
call :DisplayGameState
call :RenderGhosts
rem call :DisplayStats

:: Win condition check
if !pelletsRemaining! LEQ 0 call :WinLevel

:: Input handling - change direction only
choice /c PXWASDC /t 1 /d C /n >nul
if errorlevel 7 (
    rem Continue - timeout or C pressed
) else if errorlevel 6 (
    set "Pacman_direction=R"
) else if errorlevel 5 (
    set "Pacman_direction=D"
) else if errorlevel 4 (
    set "Pacman_direction=L"
) else if errorlevel 3 (
    set "Pacman_direction=U"
) else if errorlevel 2 (
    exit
) else if errorlevel 1 (
    goto :pauseMode
)
goto :gameLoop

:pauseMode
if not defined PAUSE_LINE set "PAUSE_LINE=32"
call :SetCursorPosition 0 !PAUSE_LINE! INFO
<nul set /p ="%ESC%[K%BRIGHT_YELLOW%PAUSED - Press P again to continue"
choice /c P /n >nul
call :SetCursorPosition 0 !PAUSE_LINE! INFO
<nul set /p ="%ESC%[K"
goto :gameLoop

:WinLevel
call :SetCursorPosition 0 30 INFO
<nul set /p ="%BRIGHT_GREEN%LEVEL !currentLevel! COMPLETE! All pellets eaten! Score: !score!"
timeout /t 2 /nobreak >nul

:: Clear the game initialized flag to trigger next level setup
set "GAME_INITIALIZED="
call :ResetPellets
goto :eof


:ResetPellets
:: ═══════════════════════════════════════════════════════════════════════════════
:: Reset all pellets from backup copy for new level
:: ═══════════════════════════════════════════════════════════════════════════════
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
                set /a "powerPelletCount+=1"
            )
        )
    )
)

:: Reset game counters
set /a "pelletsEaten=0"
set /a "fruitActive=0"
set /a "fruitSpawned1=0"
set /a "fruitSpawned2=0"

:: Reset Pacman to spawn position
set /a "PacmanX=pacManSpawnX"
set /a "PacmanY=pacManSpawnY"
set "Pacman_direction=X"

:: Reset ghosts to spawn positions
set /a "BlinkyX=ghostGateX"
set /a "BlinkyY=ghostGateY-1"
set "Blinky_direction=U"
set /a "PinkyX=ghostGateX+1"
set /a "PinkyY=ghostGateY-1"
set "Pinky_direction=U"
set /a "InkyX=ghostGateX+2"
set /a "InkyY=ghostGateY-1"
set "Inky_direction=U"
set /a "ClydeX=ghostGateX+3"
set /a "ClydeY=ghostGateY-1"
set "Clyde_direction=U"

goto :eof

:: ╔════════════════════════════════════════════╗
:: ║        Power Pellet Flash System          ║
:: ╚════════════════════════════════════════════╝

:UpdatePowerPelletFlash
:: ═══════════════════════════════════════════════════════════════════════════════
:: OPTIMIZATION: Efficient Power Pellet Flashing System
:: ═══════════════════════════════════════════════════════════════════════════════  
:: ALGORITHM: Time-based flashing alternates between normal/flash colors
:: PERFORMANCE: Batch updates all power pellets using indexed position arrays
:: EFFICIENCY: Only processes active pellets (powerPelletCount), skips removed ones
:: Set flash color based on state
if !powerPelletFlashState! equ 1 (
    set "powerPelletFlashColor=%POWER_PELLET_COLOR_FLASH%"
) else (
    set "powerPelletFlashColor=%POWER_PELLET_COLOR_NORMAL%"
)

:: Update all active power pellets - use actual count
if !powerPelletCount! GTR 0 (
    set /a "maxIndex=powerPelletCount-1"
    for /L %%i in (0,1,!maxIndex!) do (
        if defined powerPelletX_%%i (
            call :SetCursorPosition !powerPelletX_%%i! !powerPelletY_%%i! MAP
            <nul set /p ="!powerPelletFlashColor!%POWER_PELLET%%RESET%"
        )
    )
)
goto :eof

:RemovePowerPelletFromTracking
:: Remove eaten power pellet from position tracking
set "targetX=%~1"
set "targetY=%~2"

:: Search through actual power pellet count
if !powerPelletCount! GTR 0 (
    set /a "maxIndex=powerPelletCount-1"
    for /L %%i in (0,1,!maxIndex!) do (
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
:: ║           Rendering Functions              ║
:: ╚════════════════════════════════════════════╝

:RenderMazeDisplay
:: Only render maze once at startup unless forced
if defined MAZE_RENDERED if not "%1"=="force" goto :eof


:: ═══════════════════════════════════════════════════════════════════════════════
:: OPTIMIZATION: Pre-calculated Gradient Zone Boundaries
:: ═══════════════════════════════════════════════════════════════════════════════
:: PERFORMANCE GAIN: Calculate 9-zone boundaries once vs per-position calculation  
:: ALGORITHM: Divides maze height into 9 color zones for smooth wall gradient effect
:: TRADE-OFF: Uses more variables but eliminates repeated division operations during rendering
if not defined GRADIENT_ZONES_CALCULATED (
    set /a "zone_height=MAP_HEIGHT/9"  
    set /a "zone_1=zone_height"
    set /a "zone_2=zone_height*2"  
    set /a "zone_3=zone_height*3"
    set /a "zone_4=zone_height*4"
    set /a "zone_5=zone_height*5"
    set /a "zone_6=zone_height*6"
    set /a "zone_7=zone_height*7"
    set /a "zone_8=zone_height*8"
    set "GRADIENT_ZONES_CALCULATED=1"
)

:: Fast row-by-row rendering with gradient support
set /a "display_end_x=MAP_WIDTH-1"
set /a "display_end_y=MAP_HEIGHT-1"

for /L %%y in (0,1,!display_end_y!) do (
    set /a "real_y=MAP_OFFSET_Y+%%y"
    <nul set /p ".=%ESC%[!real_y!;%MAP_OFFSET_X%H"
    set "MAZE_ROW="
    
    :: Calculate gradient color for this row - 9 ZONE LOGIC
    if %%y LEQ !zone_1! (
        set "ROW_WALL_COLOR=%WALL_COLOR_TOP%"
    ) else if %%y LEQ !zone_2! (
        set "ROW_WALL_COLOR=%WALL_COLOR_MID1%"
    ) else if %%y LEQ !zone_3! (
        set "ROW_WALL_COLOR=%WALL_COLOR_MID2%"
    ) else if %%y LEQ !zone_4! (
        set "ROW_WALL_COLOR=%WALL_COLOR_MID3%"
    ) else if %%y LEQ !zone_5! (
        set "ROW_WALL_COLOR=%WALL_COLOR_MID4%"
    ) else if %%y LEQ !zone_6! (
        set "ROW_WALL_COLOR=%WALL_COLOR_MID5%"
    ) else if %%y LEQ !zone_7! (
        set "ROW_WALL_COLOR=%WALL_COLOR_MID6%"
    ) else if %%y LEQ !zone_8! (
        set "ROW_WALL_COLOR=%WALL_COLOR_MID7%"
    ) else (
        set "ROW_WALL_COLOR=%WALL_COLOR_BOTTOM%"
    )
    
    for /L %%x in (0,1,!display_end_x!) do (
        set "char=!mazeDisplayData[%%x,%%y]!"
        if defined char (
            :: Enhanced inline color logic with gradient support
            if "!char!"=="%BLANK_PATH%" (
                set "MAZE_ROW=!MAZE_ROW!%BLANK_PATH_COLOR%!char!"
            ) else if "!char!"=="%PELLET%" (
                set "MAZE_ROW=!MAZE_ROW!%PELLET_COLOR%!char!"
            ) else if "!char!"=="%BLANK_VOID%" (
                set "MAZE_ROW=!MAZE_ROW!%BLANK_VOID_COLOR%!char!"
            ) else if "!char!"=="%POWER_PELLET%" (
                set "MAZE_ROW=!MAZE_ROW!%POWER_PELLET_COLOR%!char!"
            ) else if "!char!"=="%TUNNEL%" (
                set "MAZE_ROW=!MAZE_ROW!%dimTunnel%%BLANK_PATH%"
            ) else if "!char!"=="%TELEPORT%" (
                set "MAZE_ROW=!MAZE_ROW!%dimTeleport%%BLANK_PATH%"
            ) else if "!char!"=="%GHOST_GATE%" (
                set "MAZE_ROW=!MAZE_ROW!%GHOST_GATE_COLOR%!char!"
            ) else (
                :: GRADIENT WALLS - Use pre-calculated row color
                set "MAZE_ROW=!MAZE_ROW!!ROW_WALL_COLOR!!char!"
            )
        )
    )
    <nul set /p ="!MAZE_ROW!"
)

set "MAZE_RENDERED=1"
goto :eof

:ColorMazeChar
set "char=%~1"
set "y_pos=%~2"

:: Check if char is undefined before processing
if not defined char goto :eof

:: Check most frequent characters first (descending frequency)
if "%char%"=="%BLANK_PATH%" (
    <nul set /p ="%BLANK_PATH_COLOR%%BLANK_PATH%"
) else if "%char%"=="%PELLET%" (
    <nul set /p ="%PELLET_COLOR%%PELLET%"
) else if "%char%"=="%BLANK_VOID%" (
    <nul set /p ="%BLANK_VOID_COLOR%%BLANK_VOID%"
) else if "%char%"=="%POWER_PELLET%" (
    <nul set /p ="%POWER_PELLET_COLOR%%POWER_PELLET%"
) else if "%char%"=="%TUNNEL%" (
    <nul set /p ="%dimTunnel%%BLANK_PATH%"
) else if "%char%"=="%TELEPORT%" (
    <nul set /p ="%dimTeleport%%BLANK_PATH%"
) else if "%char%"=="%GHOST_GATE%" (
    <nul set /p ="%GHOST_GATE_COLOR%%GHOST_GATE%"
) else (
    :: GRADIENT WALL COLORS - Calculate based on Y position
    call :GetGradientWallColor %y_pos%
    <nul set /p ="!GRADIENT_WALL_COLOR!%char%"
)
goto :eof

:GetGradientWallColor
set /a "y_pos=%~1"
:: Use pre-calculated gradient zones - Select color based on Y position
if %y_pos% LEQ %zone_1% (
    set "GRADIENT_WALL_COLOR=%WALL_COLOR_TOP%"
) else if %y_pos% LEQ %zone_2% (
    set "GRADIENT_WALL_COLOR=%WALL_COLOR_MID1%"
) else if %y_pos% LEQ %zone_3% (
    set "GRADIENT_WALL_COLOR=%WALL_COLOR_MID2%"
) else if %y_pos% LEQ %zone_4% (
    set "GRADIENT_WALL_COLOR=%WALL_COLOR_MID3%"
) else if %y_pos% LEQ %zone_5% (
    set "GRADIENT_WALL_COLOR=%WALL_COLOR_MID4%"
) else if %y_pos% LEQ %zone_6% (
    set "GRADIENT_WALL_COLOR=%WALL_COLOR_MID5%"
) else if %y_pos% LEQ %zone_7% (
    set "GRADIENT_WALL_COLOR=%WALL_COLOR_MID6%"
) else if %y_pos% LEQ %zone_8% (
    set "GRADIENT_WALL_COLOR=%WALL_COLOR_MID7%"
) else (
    set "GRADIENT_WALL_COLOR=%WALL_COLOR_BOTTOM%"
)
goto :eof

:RenderGhosts
:: Ultra-fast render - restore old positions and draw new ones
:: Restore old positions using ColorMazeChar like Pac-Man does
set "restoreB=!mazeDisplayData[%BlinkyPrevX%,%BlinkyPrevY%]!" & if "!restoreB!"=="" set "restoreB= "
set "restoreK=!mazeDisplayData[%PinkyPrevX%,%PinkyPrevY%]!" & if "!restoreK!"=="" set "restoreK= "
set "restoreI=!mazeDisplayData[%InkyPrevX%,%InkyPrevY%]!" & if "!restoreI!"=="" set "restoreI= "
set "restoreC=!mazeDisplayData[%ClydePrevX%,%ClydePrevY%]!" & if "!restoreC!"=="" set "restoreC= "

call :SetCursorPosition !BlinkyPrevX! !BlinkyPrevY! MAP
call :ColorMazeChar "!restoreB!" !BlinkyPrevY!
call :SetCursorPosition !PinkyPrevX! !PinkyPrevY! MAP
call :ColorMazeChar "!restoreK!" !PinkyPrevY!
call :SetCursorPosition !InkyPrevX! !InkyPrevY! MAP
call :ColorMazeChar "!restoreI!" !InkyPrevY!
call :SetCursorPosition !ClydePrevX! !ClydePrevY! MAP
call :ColorMazeChar "!restoreC!" !ClydePrevY!

:: Draw all entities at new positions
call :SetCursorPosition !PacmanX! !PacmanY! MAP
<nul set /p ="%YELLOW%P"
call :SetCursorPosition !BlinkyX! !BlinkyY! MAP
<nul set /p ="%RED%B"
call :SetCursorPosition !PinkyX! !PinkyY! MAP
<nul set /p ="%PINKY_COLOR%K"
call :SetCursorPosition !InkyX! !InkyY! MAP
<nul set /p ="%CYAN%I"
call :SetCursorPosition !ClydeX! !ClydeY! MAP
<nul set /p ="%CLYDE_COLOR%C"
goto :eof

:: ╔════════════════════════════════════════════╗
:: ║            Utility Functions               ║
:: ╚════════════════════════════════════════════╝
:SetCursorPosition
set "x=%~1"
set "y=%~2" 
set "element=%~3"

:: Set defaults if offset variables not defined
if not defined MAP_OFFSET_X set "MAP_OFFSET_X=0"
if not defined MAP_OFFSET_Y set "MAP_OFFSET_Y=5"
if not defined INFO_OFFSET_X set "INFO_OFFSET_X=0"
if not defined INFO_OFFSET_Y set "INFO_OFFSET_Y=0"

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
:: ║          Enhanced Debug Display            ║
:: ╚════════════════════════════════════════════╝
:DisplayGameState
:: Set defaults if display line variables not defined  
if not defined PACMAN_DISPLAY_LINE set "PACMAN_DISPLAY_LINE=4"
if not defined PELLET_DISPLAY_LINE set "PELLET_DISPLAY_LINE=2"
if not defined CONTROLS_DISPLAY_LINE set "CONTROLS_DISPLAY_LINE=3"

rem :: Enhanced game state display with speed and mode
rem call :SetCursorPosition 0 !PACMAN_DISPLAY_LINE! INFO
rem <nul set /p ="%ESC%[K%BRIGHT_YELLOW%Pacman: (!PacmanX!,!PacmanY!) Dir:!Pacman_direction!"

:: Pellet and score display
call :SetCursorPosition 0 !PELLET_DISPLAY_LINE! INFO
<nul set /p ="%ESC%[K%BRIGHT_GREEN%Score: !score! %CYAN%| Pellets Remaining: !pelletsRemaining! %YELLOW%| Eaten: !pelletsEaten! %MAGENTA%| Power: !powerPelletCount!"

rem :: Blinky debug display
rem call :DisplayGhost BLINKY !BLINKY_DISPLAY_LINE!

rem :: Pinky debug display
rem call :DisplayGhost PINKY !PINKY_DISPLAY_LINE!

rem :: Inky debug display
rem if not defined INKY_DISPLAY_LINE set /a "INKY_DISPLAY_LINE=PINKY_DISPLAY_LINE+1"
rem call :DisplayGhost INKY !INKY_DISPLAY_LINE!

:: Controls display
call :SetCursorPosition 0 !CONTROLS_DISPLAY_LINE! INFO
<nul set /p ="%ESC%[K%GRAY%Controls: %WHITE%W/A/S/D=Move %WHITE%P=Pause %WHITE%X=Exit %WHITE%C=Continue"

goto :eof

:DisplayStats
:: Set defaults if display line variables not defined
if not defined STATS_DISPLAY_LINE set "STATS_DISPLAY_LINE=28"

call :SetCursorPosition 0 !STATS_DISPLAY_LINE! INFO
rem <nul set /p ="%ESC%[K%GRAY%Step: !gameStep! | Total Distance: !totalDistance! | Status: GRADIENT WALLS + POWER PELLETS + PINKY ACTIVE"

set /a "statsLine2=STATS_DISPLAY_LINE+1"
call :SetCursorPosition 0 !statsLine2! INFO
rem <nul set /p ="%ESC%[K%GRAY%Press Ctrl+C to exit | Gradient Wall System v1.0 | Dual Ghost AI"
goto :eof

:DrawTitle
:: Simple title bar at top of screen using basic characters
<nul set /p ".=%ESC%[1;1H"
<nul set /p ="%BRIGHT_YELLOW%============================================================================"
<nul set /p ".=%ESC%[2;1H"
<nul set /p ="%BRIGHT_RED%PAC-MAN AI CONCEPT - %YELLOW%Gradient Walls + Power Pellets + PINKY - %GRAY%Prototype v1.1"
<nul set /p ".=%ESC%[3;1H"
<nul set /p ="%BRIGHT_YELLOW%============================================================================"
goto :eof

:: ╔════════════════════════════════════════════╗
:: ║            Pacman Movement                 ║
:: ╚════════════════════════════════════════════╝

:: *** TRY MOVE FUNCTION - MAIN PACMAN MOVEMENT HANDLER ***
:: *** ENHANCED TRY MOVE FUNCTION WITH TELEPORT SUPPORT ***
:TryMove
set /a "testPacmanX=PacmanX+%1"
set /a "testPacmanY=PacmanY+%2"
set "newDirection=%3"

:: Debug output
rem call :SetCursorPosition 0 19 INFO
:: Movement validation - check if target tile is valid (0-9 are legit movements)
set "targetTile=!roadMapData[%testPacmanX%,%testPacmanY%]!"

rem :: Display debug info in debug area  
rem if not defined BLINKY_DISPLAY_LINE set "BLINKY_DISPLAY_LINE=5"
rem if not defined PINKY_DISPLAY_LINE set /a "PINKY_DISPLAY_LINE=BLINKY_DISPLAY_LINE+1"
rem set /a "debugLine=PINKY_DISPLAY_LINE+1"
rem call :SetCursorPosition 0 !debugLine! INFO
rem <nul set /p ="%ESC%[K%WHITE%TryMove: testX=%testPacmanX% testY=%testPacmanY% tile='!targetTile!' "

if "!targetTile!"=="" goto :eof
if !targetTile! EQU 0 goto :eof
if !targetTile! LSS 1 goto :eof
if !targetTile! GTR 9 goto :eof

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

::  *** IMPROVED MOVEPACMAN WITH HYBRID PELLET EATING ***
:MovePacman
:: Restore old position by looking up maze data directly with gradient support
set "restoreChar=!mazeDisplayData[%PacmanPrevX%,%PacmanPrevY%]!"
if "!restoreChar!"=="" set "restoreChar= "
call :SetCursorPosition !PacmanPrevX! !PacmanPrevY! MAP  
call :ColorMazeChar "!restoreChar!" !PacmanPrevY!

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
) else if "!pelletValue!"=="2" (
    :: Power pellet - 50 points + remove from tracking
    set /a "score+=50"
    set /a "pelletsEaten+=1"
    set /a "pelletsRemaining-=1"
	set /a "powerPelletCount-=1"
    set "pelletMap[%PacmanX%,%PacmanY%]=0"
    set "mazeDisplayData[%PacmanX%,%PacmanY%]=%BLANK_PATH%"
    call :RemovePowerPelletFromTracking %PacmanX% %PacmanY%
    :: TODO: Activate ghost frightened mode
    set /a "powerPelletTimer=300"
)

:: FRUIT SYSTEM - Step 3: Spawn fruit in maze data (like pellets)
if !pelletsEaten! EQU !fruitAppearDots[1]! if !fruitSpawned1! EQU 0 (
    set "fruitActive=1"
    set "fruitTimer=!fruitDisplayTime!"
    set "fruitSpawned1=1"
    
  
    :: Put fruit character on the map like a sprite
    call :SetCursorPosition !fruitX! !fruitY! MAP
    <nul set /p ="!fruitColor[%currentLevel%]!!fruitChar[%currentLevel%]!"
	call :SetCursorPosition 0 21 INFO
    <nul set /p ="%ESC%[K!fruitColor[%currentLevel%]!!fruitName[%currentLevel%]! spawned! ~press any key~"
	pause > nul
)


:: FRUIT SYSTEM - Step 4: Collision detection (eating fruit)
if !fruitActive! EQU 1 (
    if !PacmanX! EQU !fruitX! if !PacmanY! EQU !fruitY! (
        call set /a "score+=%%fruitBonus[%currentLevel%]%%"
        set /a "totalFruitsEaten+=1"
        set "fruitActive=0"
        rem call :SetCursorPosition 0 21 INFO
        rem call set "bonusPoints=%%fruitBonus[%currentLevel%]%%"
        rem call :SetCursorPosition 0 19 INFO
        rem <nul set /p ="%ESC%[K!fruitColor[%currentLevel%]!!fruitName[%currentLevel%]! eaten! +"
        rem <nul set /p ="!bonusPoints! "
        rem <nul set /p ="points! ~press any key~"
pause > nul

     )
)

:: Draw Pacman at new position
call :SetCursorPosition !PacmanX! !PacmanY! MAP
<nul set /p ="%YELLOW%P"

:: Store coordinates for next restoration  
set "PacmanPrevX=%PacmanX%"
set "PacmanPrevY=%PacmanY%"
goto :eof




:: ╔════════════════════════════════════════════╗
:: ║              Entity Management             ║
:: ╚════════════════════════════════════════════╝
:SetPacmanNode
:: Simple direct lookup using nodeMap data
rem call set /a "Pacman_node=%%nodeMap[%PacmanX%,%PacmanY%]%%"
goto :eof

:: ╔════════════════════════════════════════════╗
:: ║            Unified Ghost System            ║
:: ╚════════════════════════════════════════════╝

:MoveGhost
:: Universal ghost movement handler - FIXED VARIABLE SYNTAX
:: Parameter: %1 = Ghost type (BLINKY, PINKY, INKY, CLYDE)
set "ghostType=%1"

:: Get ghost-specific variables using CORRECT batch syntax
if "%ghostType%"=="BLINKY" (
    set "ghostX=!BlinkyX!"
    set "ghostY=!BlinkyY!"
    set "ghostDir=!Blinky_direction!"
) else if "%ghostType%"=="PINKY" (
    set "ghostX=!PinkyX!"
    set "ghostY=!PinkyY!"
    set "ghostDir=!Pinky_direction!"
) else if "%ghostType%"=="INKY" (
    set "ghostX=!InkyX!"
    set "ghostY=!InkyY!"
    set "ghostDir=!Inky_direction!"
) else if "%ghostType%"=="CLYDE" (
    set "ghostX=!ClydeX!"
    set "ghostY=!ClydeY!"
    set "ghostDir=!Clyde_direction!"
)

rem :: DEBUG: Show what each ghost is doing
rem if not defined GHOST_DEBUG_LINE set /a "GHOST_DEBUG_LINE=PINKY_DISPLAY_LINE+2"
rem call :SetCursorPosition 0 !GHOST_DEBUG_LINE! INFO
rem <nul set /p ="%ESC%[K%WHITE%DEBUG %ghostType%: pos=(!ghostX!,!ghostY!) dir=!ghostDir! "

:: Store old position for later restoration (minimize flicker)
set "oldGhostX=!ghostX!"
set "oldGhostY=!ghostY!"

:: Move in current direction first
if "!ghostDir!"=="U" set /a "ghostY-=1"
if "!ghostDir!"=="D" set /a "ghostY+=1"
if "!ghostDir!"=="L" set /a "ghostX-=1"
if "!ghostDir!"=="R" set /a "ghostX+=1"

:: Handle teleport FIRST - wrap to tunnel entrances like Pac-Man
if !ghostX! LSS 0 set /a "ghostX=MAP_WIDTH-2"
if !ghostX! GEQ !MAP_WIDTH! set /a "ghostX=1"

:: Check if new position is valid before updating
set "newTile=!roadMapData[%ghostX%,%ghostY%]!"
if "!newTile!"=="" goto :eof
if "!newTile!"=="0" goto :eof

:: Update ghost position variables and store previous positions
if "%ghostType%"=="BLINKY" (
    set "BlinkyPrevX=!oldGhostX!"
    set "BlinkyPrevY=!oldGhostY!"
    set "BlinkyX=!ghostX!"
    set "BlinkyY=!ghostY!"
) else if "%ghostType%"=="PINKY" (
    set "PinkyPrevX=!oldGhostX!"
    set "PinkyPrevY=!oldGhostY!"
    set "PinkyX=!ghostX!"
    set "PinkyY=!ghostY!"
) else if "%ghostType%"=="INKY" (
    set "InkyPrevX=!oldGhostX!"
    set "InkyPrevY=!oldGhostY!"
    set "InkyX=!ghostX!"
    set "InkyY=!ghostY!"
) else if "%ghostType%"=="CLYDE" (
    set "ClydePrevX=!oldGhostX!"
    set "ClydePrevY=!oldGhostY!"
    set "ClydeX=!ghostX!"
    set "ClydeY=!ghostY!"
)
 
:: Handle tile behavior based on tile we just moved onto
if "!newTile!"=="3" (
    call :GetBestDirection !ghostX! !ghostY! %ghostType% !ghostDir!
    if "%ghostType%"=="BLINKY" set "Blinky_direction=!bestDirection!"
    if "%ghostType%"=="PINKY" set "Pinky_direction=!bestDirection!"
    if "%ghostType%"=="INKY" set "Inky_direction=!bestDirection!"
    if "%ghostType%"=="CLYDE" set "Clyde_direction=!bestDirection!"
) else if "!newTile!"=="4" (
    call :GetBestDirection !ghostX! !ghostY! %ghostType% !ghostDir!
    if "%ghostType%"=="BLINKY" set "Blinky_direction=!bestDirection!"
    if "%ghostType%"=="PINKY" set "Pinky_direction=!bestDirection!"
    if "%ghostType%"=="INKY" set "Inky_direction=!bestDirection!"
    if "%ghostType%"=="CLYDE" set "Clyde_direction=!bestDirection!"
)

:: Handle forced turns based on new tile
if "!newTile!"=="5" (
    if "!ghostDir!"=="L" (
        if "%ghostType%"=="BLINKY" set "Blinky_direction=U"
        if "%ghostType%"=="PINKY" set "Pinky_direction=U"
        if "%ghostType%"=="INKY" set "Inky_direction=U"
        if "%ghostType%"=="CLYDE" set "Clyde_direction=U"
    )
    if "!ghostDir!"=="D" (
        if "%ghostType%"=="BLINKY" set "Blinky_direction=R"
        if "%ghostType%"=="PINKY" set "Pinky_direction=R"
        if "%ghostType%"=="INKY" set "Inky_direction=R"
        if "%ghostType%"=="CLYDE" set "Clyde_direction=R"
    )
)
if "!newTile!"=="6" (
    if "!ghostDir!"=="L" (
        if "%ghostType%"=="BLINKY" set "Blinky_direction=D"
        if "%ghostType%"=="PINKY" set "Pinky_direction=D"
        if "%ghostType%"=="INKY" set "Inky_direction=D"
        if "%ghostType%"=="CLYDE" set "Clyde_direction=D"
    )
    if "!ghostDir!"=="U" (
        if "%ghostType%"=="BLINKY" set "Blinky_direction=R"
        if "%ghostType%"=="PINKY" set "Pinky_direction=R"
        if "%ghostType%"=="INKY" set "Inky_direction=R"
        if "%ghostType%"=="CLYDE" set "Clyde_direction=R"
    )
)
if "!newTile!"=="7" (
    if "!ghostDir!"=="R" (
        if "%ghostType%"=="BLINKY" set "Blinky_direction=U"
        if "%ghostType%"=="PINKY" set "Pinky_direction=U"
        if "%ghostType%"=="INKY" set "Inky_direction=U"
        if "%ghostType%"=="CLYDE" set "Clyde_direction=U"
    )
    if "!ghostDir!"=="D" (
        if "%ghostType%"=="BLINKY" set "Blinky_direction=L"
        if "%ghostType%"=="PINKY" set "Pinky_direction=L"
        if "%ghostType%"=="INKY" set "Inky_direction=L"
        if "%ghostType%"=="CLYDE" set "Clyde_direction=L"
    )
)
if "!newTile!"=="8" (
    if "!ghostDir!"=="U" (
        if "%ghostType%"=="BLINKY" set "Blinky_direction=L"
        if "%ghostType%"=="PINKY" set "Pinky_direction=L"
        if "%ghostType%"=="INKY" set "Inky_direction=L"
        if "%ghostType%"=="CLYDE" set "Clyde_direction=L"
    )
    if "!ghostDir!"=="R" (
        if "%ghostType%"=="BLINKY" set "Blinky_direction=D"
        if "%ghostType%"=="PINKY" set "Pinky_direction=D"
        if "%ghostType%"=="INKY" set "Inky_direction=D"
        if "%ghostType%"=="CLYDE" set "Clyde_direction=D"
    )
)

:: Tiles 1,2: Keep current direction (no action needed)
goto :eof
)
if "!newTile!"=="7" (
    if "!ghostDir!"=="R" set "%ghostType%_direction=U" 
    if "!ghostDir!"=="D" set "%ghostType%_direction=L"
)
if "!newTile!"=="8" (
    if "!ghostDir!"=="U" set "%ghostType%_direction=L"
    if "!ghostDir!"=="R" set "%ghostType%_direction=D"
)

:: Tiles 1,2: Keep current direction (no action needed)
goto :eof

:DisplayGhost
:: Universal ghost debug display - FIXED VARIABLE SYNTAX
:: Parameters: %1 = Ghost type, %2 = Display line
set "ghostType=%1"
set "displayLine=%2"

:: Set defaults for display lines
if not defined BLINKY_DISPLAY_LINE set "BLINKY_DISPLAY_LINE=5"
if not defined PINKY_DISPLAY_LINE set /a "PINKY_DISPLAY_LINE=BLINKY_DISPLAY_LINE+1"

:: Get ghost-specific variables using CORRECT batch syntax
if "%ghostType%"=="BLINKY" (
    set "ghostX=!BlinkyX!"
    set "ghostY=!BlinkyY!"
    set "ghostDir=!Blinky_direction!"
    set "ghostNode=!BlinkyNode!"
    set "ghostName=Blinky"
    set "ghostColor=%RED%"
    set "actualDisplayLine=!BLINKY_DISPLAY_LINE!"
) else if "%ghostType%"=="PINKY" (
    set "ghostX=!PinkyX!"
    set "ghostY=!PinkyY!"
    set "ghostDir=!Pinky_direction!"
    set "ghostNode=!PinkyNode!"
    set "ghostName=Pinky"
    set "ghostColor=%PINKY_COLOR%"
    set "actualDisplayLine=!PINKY_DISPLAY_LINE!"
) else if "%ghostType%"=="INKY" (
    set "ghostX=!InkyX!"
    set "ghostY=!InkyY!"
    set "ghostDir=!Inky_direction!"
    set "ghostNode=!InkyNode!"
    set "ghostName=Inky"
    set "ghostColor=%CYAN%"
    set "actualDisplayLine=!INKY_DISPLAY_LINE!"
) else if "%ghostType%"=="CLYDE" (
    set "ghostX=!ClydeX!"
    set "ghostY=!ClydeY!"
    set "ghostDir=!Clyde_direction!"
    set "ghostNode=!ClydeNode!"
    set "ghostName=Clyde"
    set "ghostColor=%CLYDE_COLOR%"
    set "actualDisplayLine=!CLYDE_DISPLAY_LINE!"
)

:: Get current tile value
call set "currentTile=%%roadMapData[!ghostX!,!ghostY!]%%"

:: Display ghost status
call :SetCursorPosition 0 !actualDisplayLine! INFO
if "!currentTile!"=="3" (
    <nul set /p ="%ESC%[K!ghostColor!!ghostName!: (!ghostX!,!ghostY!) Dir:!ghostDir! Tile:!currentTile! NODE:!ghostNode!"
) else if "!currentTile!"=="4" (
    <nul set /p ="%ESC%[K!ghostColor!!ghostName!: (!ghostX!,!ghostY!) Dir:!ghostDir! Tile:!currentTile! NODE:!ghostNode!"
) else (
    <nul set /p ="%ESC%[K!ghostColor!!ghostName!: (!ghostX!,!ghostY!) Dir:!ghostDir! Tile:!currentTile! (not a node)"
)
goto :eof

:GetBestDirection
:: Params: %1=ghostX, %2=ghostY, %3=ghostType, %4=currentDir
set /a "ghostX=%1"
set /a "ghostY=%2"
set "ghostType=%3"
set "currentDir=%4"

:: Opposite directions (U->D, etc.)
set "Opposite[U]=D"
set "Opposite[D]=U"
set "Opposite[L]=R"
set "Opposite[R]=L"
call set "skipDir=%%Opposite[%currentDir%]%%"

:: Determine target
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
    :: Step 1: 2 tiles ahead of Pac-Man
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

    if !targetX! LSS 0 set /a targetX=0
    if !targetY! LSS 0 set /a targetY=0
    if !targetX! GEQ !MAP_WIDTH! set /a targetX=MAP_WIDTH-1
    if !targetY! GEQ !MAP_HEIGHT! set /a targetY=MAP_HEIGHT-1
) else if "%ghostType%"=="CLYDE" (
    REM Clyde's unique behavior: chase when far, scatter when close
    set /a "dx=ghostX-PacmanX", "dy=ghostY-PacmanY"
    if !dx! LSS 0 set /a "dx=0-dx"
    if !dy! LSS 0 set /a "dy=0-dy"
    set /a "distanceToPacman=dx+dy"
    
    if !distanceToPacman! GTR %CLYDE_SCATTER_DISTANCE% (
        REM Far from Pac-Man: Chase directly like Blinky
        set /a "targetX=PacmanX", "targetY=PacmanY"
    ) else (
        REM Close to Pac-Man: Retreat to scatter corner
        set /a "targetX=!Clyde[scatterX]!", "targetY=!Clyde[scatterY]!"
    )
)

:: Start directional evaluation
set "bestDirection="
set /a "bestDistance=999"

call :CheckDir U  0 -1
call :CheckDir R  1  0
call :CheckDir D  0  1
call :CheckDir L -1  0

goto :eof

:CheckDir
:: Params: %1=Dir, %2=dx, %3=dy
set "dir=%1"
set /a "dx=%2", "dy=%3"
if "%dir%"=="%skipDir%" goto :eof

set /a "testX=ghostX+dx", "testY=ghostY+dy"
call set "testTile=%%roadMapData[!testX!,!testY!]%%"
if "!testTile!" GTR "0" (
    set /a "dx2=targetX-testX", "dy2=targetY-testY"
    if !dx2! LSS 0 set /a "dx2=-dx2"
    if !dy2! LSS 0 set /a "dy2=-dy2"
    set /a "dist=dx2+dy2"
    if !dist! LEQ !bestDistance! (
        set "bestDirection=%dir%"
        set /a "bestDistance=dist"
    )
)
goto :eof


:TargetInky
:: Inky - Complex targeting using Pac-Man + Blinky position
:: Step 1: Find point 2 tiles ahead of Pac-Man
set /a "targetX=PacmanX"
set /a "targetY=PacmanY"

if "!Pacman_direction!"=="U" set /a "targetY=PacmanY-2"
if "!Pacman_direction!"=="D" set /a "targetY=PacmanY+2"
if "!Pacman_direction!"=="L" set /a "targetX=PacmanX-2"
if "!Pacman_direction!"=="R" set /a "targetX=PacmanX+2"

:: Step 2: Create vector from Blinky to that point and double it
set /a "vectorX=targetX-BlinkyX"
set /a "vectorY=targetY-BlinkyY"
set /a "targetX=BlinkyX+(vectorX*2)"
set /a "targetY=BlinkyY+(vectorY*2)"

:: Ensure target stays within map bounds
if !targetX! LSS 0 set /a "targetX=0"
if !targetY! LSS 0 set /a "targetY=0"
if !targetX! GEQ !MAP_WIDTH! set /a "targetX=MAP_WIDTH-1"
if !targetY! GEQ !MAP_HEIGHT! set /a "targetY=MAP_HEIGHT-1"
goto :StartDirectionChecks

:TargetClyde
:: Clyde - Scatter when close (to be implemented)
set /a "targetX=PacmanX"
set /a "targetY=PacmanY"
goto :StartDirectionChecks

:: Usage examples:
:: call :GetBestDirection !BlinkyX! !BlinkyY! BLINKY !Blinky_direction!
:: set "Blinky_direction=!bestDirection!"
::
:: call :GetBestDirection !PinkyX! !PinkyY! PINKY !Pinky_direction!  
:: set "Pinky_direction=!bestDirection!"
::
:: call :GetBestDirection !InkyX! !InkyY! INKY !Inky_direction!
:: set "Inky_direction=!bestDirection!"




:CalculateDistance
:: Calculate Manhattan distance between two nodes
set "fromNode=%1"
set "toNode=%2"
set "resultVar=%3"

set "nodeX=!node[%fromNode%,X]!"
set "nodeY=!node[%fromNode%,Y]!"
set "targetX=!node[%toNode%,X]!"
set "targetY=!node[%toNode%,Y]!"

set /a "dx=nodeX-targetX"
set /a "dy=nodeY-targetY"
if !dx! LSS 0 set /a "dx=-dx"
if !dy! LSS 0 set /a "dy=-dy"
set /a "%resultVar%=dx+dy"
goto :eof

:CalculateDistanceToCoords
:: Calculate Manhattan distance from node to specific coordinates
set "fromNode=%1"
set "targetX=%2"
set "targetY=%3"
set "resultVar=%4"

set "nodeX=!node[%fromNode%,X]!"
set "nodeY=!node[%fromNode%,Y]!"

set /a "dx=nodeX-targetX"
set /a "dy=nodeY-targetY"
if !dx! LSS 0 set /a "dx=-dx"
if !dy! LSS 0 set /a "dy=-dy"

set /a "%resultVar%=dx+dy"
goto :eof

:MoveBlinky
call :MoveGhost BLINKY
goto :eof

:MovePinky
call :MoveGhost PINKY
goto :eof

:MoveInky
call :MoveGhost INKY
goto :eof

:MoveClyde
call :MoveGhost CLYDE
goto :eof

:SetGhostScatterCoordinates
    REM ═══════════════════════════════════════════════════════════════════════════════
    REM  GHOST SCATTER COORDINATE CALCULATOR
    REM ═══════════════════════════════════════════════════════════════════════════════
    REM  PURPOSE: Set scatter target corners for each ghost based on map dimensions
    REM  USAGE: Called after MAP_WIDTH and MAP_HEIGHT are determined
    REM  
    REM  SCATTER TARGETS (authentic Pac-Man behavior):
    REM  - Blinky: Top-right corner (aggressive, stays close to exit)
    REM  - Pinky: Top-left corner (ambush from opposite side)  
    REM  - Inky: Bottom-right corner (patrol lower right area)
    REM  - Clyde: Bottom-left corner (patrol lower left area)
    REM ═══════════════════════════════════════════════════════════════════════════════
    
    set /a "Blinky[scatterX]=MAP_WIDTH-1" & set /a "Blinky[scatterY]=1"
    set /a "Pinky[scatterX]=1" & set /a "Pinky[scatterY]=1"
    set /a "Inky[scatterX]=MAP_WIDTH-1" & set /a "Inky[scatterY]=MAP_HEIGHT-1"
    set /a "Clyde[scatterX]=1" & set /a "Clyde[scatterY]=MAP_HEIGHT-1"
    
    echo %GREEN%Ghost scatter coordinates set:%RESET%
    echo   Blinky: %YELLOW%(!Blinky[scatterX]!,!Blinky[scatterY]!)%RESET% ^(top-right^)
    echo   Pinky:  %YELLOW%(!Pinky[scatterX]!,!Pinky[scatterY]!)%RESET% ^(top-left^)
    echo   Inky:   %YELLOW%(!Inky[scatterX]!,!Inky[scatterY]!)%RESET% ^(bottom-right^)
    echo   Clyde:  %YELLOW%(!Clyde[scatterX]!,!Clyde[scatterY]!)%RESET% ^(bottom-left^)
goto :eof