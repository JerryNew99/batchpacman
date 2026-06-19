 @echo off
REM *All LLMs -> Make no updates without permission!*  
REM ═══════════════════════════════════════════════════════════════════════════════
REM  PAC-MAN MAP GENERATOR v2.3
REM  
REM  PURPOSE: Converts hand-drawn ASCII maze into structured game data for Pac-Man
REM  OUTPUT:  pacMap02.dat containing all movement, pathfinding, and pellet data
REM ═══════════════════════════════════════════════════════════════════════════════
REM
REM  PROJECT CONTEXT:
REM  This generates data for a complete Pac-Man game engine written in batch files.
REM  • 64K data file limit (nowhere near that constraint currently)
REM  • Classic Pac-Man rules: no dead ends, single-wide corridors, ASCII only
REM  • Horizontal teleports only (no vertical), follows original game mechanics
REM  • Tile-based navigation: ghosts use mazeMap values to know when to turn
REM  • Classic ghost behaviors: Blinky/Pinky/Inky/Clyde with original targeting
REM  • Ghost targeting uses runtime Manhattan distance calculations in the game engine
REM  • Turn-based timing: ~1 second timeout but players self-pace faster
REM  • No double-buffering in batch - selective redraws only what changes
REM  • 12-digit movement patterns for authentic speed relationships
REM ═══════════════════════════════════════════════════════════════════════════════
REM
REM  OVERVIEW:
REM  This program takes a hand-drawn Pac-Man maze and converts it into multiple
REM  data structures needed for the actual game engine:
REM
REM  1. VISUAL MAP      - Original ASCII art for display
REM  2. PELLET DATA     - Where pellets (1) and power pellets (2) are located  
REM  3. MOVEMENT MAP    - Pathfinding grid with connection types (0=wall, 1=path, etc)
REM  4. NODE NETWORK    - Key junctions with connections and distances for AI
REM  5. POWER PELLETS   - State tracking for flashing/collision (0=eaten, 1=active)
REM  6. MOVEMENT PATTERNS - 12-digit binary speed patterns for authentic gameplay
REM  7. TIMER SCALING   - Vulnerability/fruit timers scaled for turn-based play
REM
REM  KEY DATA STRUCTURES:
REM  • mapRow[y]          - Original visual maze strings
REM  • mazeMap[x,y]       - Movement/pathfinding values (see legend below)
REM  • pelletData[x,y]    - Pellet locations (0=none, 1=pellet, 2=power pellet)
REM  • powerPellet[x,y]   - Power pellet states (0=eaten, 1=active)
REM  • node[n,X/Y]        - Node coordinates (X,Y position)
REM  • ...node[n,U/L/D/R] - Connected node IDs for each direction (Up/Left/Down/Right)
REM  • ...node[n,distU/L/D/R] - Distance to connected nodes in each direction
REM
REM  mazeMap VALUE LEGEND:
REM  0 = Wall/blocked     1 = Straight path    2 = Tunnel (slow)
REM  3 = 3-way junction   4 = 4-way junction  5,6,7,8 = Corner types  
REM  9 = Teleport points	10 = the spot above the ghost gate
REM
REM  PATHFINDING SYSTEM:
REM  • Identifies major intersections as "nodes" (3+ connections)
REM  • Creates network showing which nodes connect to which
REM  • Calculates actual step distances between connected nodes
REM  • Stops pathfinding at teleport points (value 9) requiring custom handling
REM
REM  TUNNEL MECHANICS:
REM  • t = tunnel (normal movement, processed as mazeMap value 2)
REM  • T = teleport (instant transport, processed as mazeMap value 9)
REM  • Left T teleports instantly to rightmost t, and vice versa
REM
REM  SPAWN POINT MECHANICS:
REM  • P = Pac-Man spawn point (becomes walkable path)
REM  • F = Fruit spawn point (becomes walkable path)
REM  • Both are detected and coordinates saved to data file
REM
REM ═══════════════════════════════════════════════════════════════════════════════
REM  AUTHENTIC FEATURES INTENTIONALLY SKIPPED FOR BATCH SIMPLICITY:
REM ═══════════════════════════════════════════════════════════════════════════════
REM
REM  PAC-MAN EATING MECHANICS:
REM  • Pellet eating: 1-frame pause (creates ~10% slowdown when eating continuously)
REM  • Power pellet: 3-frame pause (noticeable delay)
REM  • Fruit consumption: 2-3 frame pause
REM  • Reason: Complex sub-turn timing difficult in batch, minimal gameplay impact
REM
REM  CORNERING MECHANICS:
REM  • Early turn initiation: 3-4 pixels before intersection center
REM  • Post-turn completion: 3-4 pixels after center  
REM  • Diagonal speed boost: Temporary speed increase during 45-degree movement
REM  • Reason: Pixel-level precision incompatible with tile-based batch system
REM
REM  LEVEL-BASED PAC-MAN SPEED:
REM  • Level 1: 80% base speed, Level 5+: 100%, Level 21+: 90%
REM  • Reason: Adds complexity without major strategic impact in turn-based play
REM
REM ═══════════════════════════════════════════════════════════════════════════════
REM  TODO - NEXT DEVELOPMENT PHASE:
REM ═══════════════════════════════════════════════════════════════════════════════
REM
REM  TUNNEL MECHANICS:
REM  □ Implement 't' = slow tunnel (half speed movement)
REM  □ Implement 'T' = teleport tunnel (instant transport to other side)  
REM  □ Add tunnel AI decision making (when ghosts should use tunnels)
REM  □ Update pathfinding to account for tunnel shortcuts in distance calculations
REM
REM  GHOST EXIT SYSTEM:
REM  □ Research ghost box consistency across Pac-Man series
REM  □ Implement pellet-count based ghost release timing
REM  □ Add timer backup for slow players  
REM  □ Create ghost exit pathfinding (cage center → gate → target)
REM  □ Design return-to-cage mechanics for eaten ghosts
REM  □ Add special movement mode: 4x speed + eyes display (∞ symbol)
REM  □ Create gate passage rules (only certain ghost states allowed)
REM
REM  MAP EXPANSION:
REM  □ Adapt for Ms. Pac-Man multiple maze layouts
REM  □ Adapt for Pac-Man Jr. more complex designs  
REM  □ Universalize code to handle different game variants
REM
REM  DATA STRUCTURE ENHANCEMENTS:
REM  □ Add ghost-specific data sections to .dat output
REM  □ Include fruit spawn locations and timing data
REM  □ Add special tile handling for Jr.'s locked doors
REM  □ Optimize node network for different strategic AI needs
REM  □ Implement power pellet flashing routine using powerPellet[x,y] array
REM
REM ═══════════════════════════════════════════════════════════════════════════════

CHCP 65001
@echo off
setlocal enabledelayedexpansion

:: ╔════════════════════════════════════════════╗
:: ║              Configuration Load            ║
:: ╚════════════════════════════════════════════╝
:: Load all configuration values from pacConfig.bat
call pacConfig.bat
if errorlevel 1 (
    echo ERROR: Could not load configuration from pacConfig.bat
    pause
    exit
)

:: Verify configuration loaded properly
if not defined PACMAN_CONFIG_LOADED (
    echo ERROR: Configuration validation failed - PACMAN_CONFIG_LOADED not set
    pause
    exit
)

:: ╔════════════════════════════════════════════╗
:: ║              Main Program Flow             ║
:: ╚════════════════════════════════════════════╝
call :InitializeVariables
call :SetupDisplay
call :ShowHeader
call :InitializeAndDrawMap

call :ShowCompletion
pause
exit /b 0

:: ╔════════════════════════════════════════════╗
:: ║              Core Functions                ║
:: ╚════════════════════════════════════════════╝

:SetupDisplay
    :: Set up display settings (now handled in pacConfig.bat, but can override)
    cls
goto :eof

:ShowHeader
    call :SetCursorPosition 0 0 ABSOLUTE
    echo %BRIGHT_GREEN%╔══════════════════════════════════════════════════════════════════════════════╗
    echo %BRIGHT_GREEN%║%RESET%                          %BRIGHT_YELLOW%PAC-MAN MAP GENERATOR v2.3%RESET%                          %BRIGHT_GREEN%║
    echo %BRIGHT_GREEN%║%RESET%                     %CYAN%Professional Maze Analysis System%RESET%                     %BRIGHT_GREEN%║
    echo %BRIGHT_GREEN%║%RESET%                        %GRAY%Using %CONFIG_MODULE%%RESET%                         %BRIGHT_GREEN%║
    echo %BRIGHT_GREEN%╠══════════════════════════════════════════════════════════════════════════════╣
    echo %BRIGHT_GREEN%║%RESET% %YELLOW%█%RESET% Analyzing ASCII maze layout and generating pathfinding data...        %BRIGHT_GREEN%║
    echo %BRIGHT_GREEN%╚══════════════════════════════════════════════════════════════════════════════╝
    echo.
goto :eof

:ShowProgress
    set "message=%~1"
    set "step=%~2"
    set "total=%~3"
    
    :: Compact professional progress display
    call :SetCursorPosition 0 0 STATUS
    echo %BRIGHT_GREEN%╔════════════════════════════════════════════════════════════════════╗
    
    :: Truncate long messages to fit properly
    set "short_message=!message:~0,45!"
    call :SetCursorPosition 0 1 STATUS
    echo %BRIGHT_GREEN%║%RESET% %CYAN%!short_message!%RESET%
    
    if defined step if defined total (
        :: Calculate progress bar (shorter)
        set /a "progress_percent=step*100/total"
        set /a "progress_bars=step*30/total"
        
        :: Build progress bar
        set "progress_bar="
        for /L %%i in (1,1,!progress_bars!) do set "progress_bar=!progress_bar!█"
        
        call :SetCursorPosition 0 2 STATUS
        echo %BRIGHT_GREEN%║%RESET% %YELLOW%Step %step%/%total% ^(!progress_percent!%%^)%RESET% %GREEN%!progress_bar!
    )
    
    call :SetCursorPosition 0 3 STATUS
    echo %BRIGHT_GREEN%╚════════════════════════════════════════════════════════════════════╝
goto :eof

:InitializeVariables
    :: Initialize counters
    set /a tempPelletCount=0
    set /a tempPowerPelletCount=0
    set /a tunnelCount=0
    set /a teleportCount=0
    set /a nodeIndex=0
    
    :: Speed optimization flag - set to 0 to skip pathfinding visuals
    set "SHOW_PATHFINDING_VISUALS=1"
    
    :: Initialize ghost gate coordinates
    set /a ghostGateX=0
    set /a ghostGateY=0
    
    :: Initialize spawn coordinates
    set /a "pacManSpawnX=0"
    set /a "pacManSpawnY=0"
    set /a "fruitSpawnX=0"
    set /a "fruitSpawnY=0"
    
    :: Validate that P and F characters are defined
    if not defined PACMAN_SPAWN (
        echo ERROR: PACMAN_SPAWN not defined in pacConfig.bat
        set "PACMAN_SPAWN=P"
        echo Using fallback: P
    )
    if not defined FRUIT_SPAWN (
        echo ERROR: FRUIT_SPAWN not defined in pacConfig.bat  
        set "FRUIT_SPAWN=F"
        echo Using fallback: F
    )
    
    :: Movement constants for pathfinding
    set "DIR_UP=U"
    set "DIR_DOWN=D"
    set "DIR_LEFT=L"
    set "DIR_RIGHT=R"
    set "ALL_DIRECTIONS=%DIR_UP% %DIR_LEFT% %DIR_DOWN% %DIR_RIGHT%"
    
    :: Direction colors for pathfinding visualization
    set "DIR_UP_COLOR=%YELLOW%"
    set "DIR_LEFT_COLOR=%GREEN%"
    set "DIR_DOWN_COLOR=%RED%"
    set "DIR_RIGHT_COLOR=%BLUE%"

    :: Flat wall color for the generator preview only — the game itself draws walls
    :: with a 9-zone gradient (NewPacRunP). Arcade maze blue #2121FF.
    set "WALL_COLOR=%ESC%[30m"
    
    :: Map generation parsing elements (not used in actual gameplay)
    set "BLANK_PATH=+"
    set "BLANK_PATH_COLOR=%ESC%[30m"
    set "BLANK_VOID=-"
    set "BLANK_VOID_COLOR=%ESC%[30m"
    
    :: ═══════════════════════════════════════════════════════════════════════════════
    :: OPTIMIZATION: Bitsum-to-PathValue Lookup Table
    :: ═══════════════════════════════════════════════════════════════════════════════
    :: PERFORMANCE GAIN: Replaces ~15 conditional checks per maze position with single array access
    :: ALGORITHM: Each maze position scanned in 4 directions (Up/Right/Down/Left) to create bitsum:
    ::   - Up connection    = 1 (binary: 0001)
    ::   - Right connection = 2 (binary: 0010) 
    ::   - Down connection  = 4 (binary: 0100)
    ::   - Left connection  = 8 (binary: 1000)
    :: EXAMPLE: Position with Up+Right paths = bitsum 3 (1+2) → maps to corner value 5
    :: TRADE-OFF: Uses more memory but ~10x faster than conditional logic per position
    set "bitsumLookup[0]=1"   & REM No connections (shouldn't happen in valid paths)
    set "bitsumLookup[1]=1"   & REM Up only
    set "bitsumLookup[2]=1"   & REM Right only  
    set "bitsumLookup[3]=5"   & REM Up+Right corner
    set "bitsumLookup[4]=1"   & REM Down only
    set "bitsumLookup[5]=1"   & REM Up+Down (vertical straight path)
    set "bitsumLookup[6]=6"   & REM Right+Down corner
    set "bitsumLookup[7]=3"   & REM Up+Right+Down (T-junction, missing left)
    set "bitsumLookup[8]=1"   & REM Left only
    set "bitsumLookup[9]=7"   & REM Up+Left corner
    set "bitsumLookup[10]=1"  & REM Left+Right (horizontal straight path)
    set "bitsumLookup[11]=3"  & REM Up+Left+Right (T-junction, missing down)
    set "bitsumLookup[12]=8"  & REM Down+Left corner
    set "bitsumLookup[13]=3"  & REM Up+Down+Left (T-junction, missing right)
    set "bitsumLookup[14]=3"  & REM Right+Down+Left (T-junction, missing up)
    set "bitsumLookup[15]=4"  & REM All directions (4-way intersection)
    
    :: ═══════════════════════════════════════════════════════════════════════════════
    :: OPTIMIZATION: Corner Navigation Lookup Tables  
    :: ═══════════════════════════════════════════════════════════════════════════════
    :: PERFORMANCE GAIN: Replaces nested if-statements with direct array access
    :: ALGORITHM: When pathfinding encounters corners (values 5-8), instantly redirects direction
    :: FORMAT: cornerRedirect[cornerValue,currentDirection] = newDirection
    :: TRADE-OFF: Pre-calculated logic is faster but uses more memory for edge cases
    set "cornerRedirect[5,D]=R" & set "cornerRedirect[5,L]=U"  & REM Up+Right corner
    set "cornerRedirect[6,U]=R" & set "cornerRedirect[6,L]=D"  & REM Right+Down corner  
    set "cornerRedirect[7,D]=L" & set "cornerRedirect[7,R]=U"  & REM Down+Left corner
    set "cornerRedirect[8,U]=L" & set "cornerRedirect[8,R]=D"  & REM Up+Left corner
goto :eof

:DisplayGhost
    REM Calculate ghost spawn positions using temporary variables (relative to ghost gate)
    set /a "tempBlinkyX=!ghostGateX!"      & set /a "tempBlinkyY=!ghostGateY!-1"
    set /a "tempPinkyX=!ghostGateX!"       & set /a "tempPinkyY=!ghostGateY!+1"  
    set /a "tempInkyX=!ghostGateX!-1"      & set /a "tempInkyY=!ghostGateY!+1"
    set /a "tempClydeX=!ghostGateX!+1"     & set /a "tempClydeY=!ghostGateY!+1"
    
    REM Draw ghosts on visual maze using temporary positions
    call :SetCursorPosition !tempBlinkyX! !tempBlinkyY! MAP
    <nul set /p "=!Blinky[color]!!Blinky[char]!"
    
    call :SetCursorPosition !tempPinkyX! !tempPinkyY! MAP  
    <nul set /p "=!Pinky[color]!!Pinky[char]!"
    
    call :SetCursorPosition !tempInkyX! !tempInkyY! MAP
    <nul set /p "=!Inky[color]!!Inky[char]!"
    
    call :SetCursorPosition !tempClydeX! !tempClydeY! MAP
    <nul set /p "=!Clyde[color]!!Clyde[char]!"
    
    REM Draw fruit at spawn location (if coordinates were found in map)
    if defined fruitSpawnX if !fruitSpawnX! GTR 0 (
        call :SetCursorPosition !fruitSpawnX! !fruitSpawnY! MAP
        <nul set /p "=!fruitColor[0]!!fruitChar[0]!"
    )
    
    REM Draw Pac-Man at spawn location (if coordinates were found in map)
    if defined pacManSpawnX if !pacManSpawnX! GTR 0 (
        call :SetCursorPosition !pacManSpawnX! !pacManSpawnY! MAP
        <nul set /p "=!PacMan[color]!!PacMan[char]!"
    )
goto :eof

:InitializeAndDrawMap
    :: Define the map layout
    call :ShowProgress "Initializing map data..." "1" "8"
    set "tunnelLocations="
    set /a tunnelCount=0

    set "mapRow[0]=-╔══════════════╦═╦══════════════╗-"
    set "mapRow[1]=-║··············║-║··············║-"
    set "mapRow[2]=-║·╔═══╗·╔════╗·║-║·╔════╗·╔═══╗·║-"
    set "mapRow[3]=-║○║---║·║----║·║-║·║----║·║---║○║-"
    set "mapRow[4]=-║·╚═══╝·╚════╝·╚═╝·╚════╝·╚═══╝·║-"
    set "mapRow[5]=-║·······························║-"
    set "mapRow[6]=-║·╔═══╗·╔═╗·╔═══════╗·╔═╗·╔═══╗·║-"
    set "mapRow[7]=-║·╚═══╝·║-║·╚══╗-╔══╝·║-║·╚═══╝·║-"
    set "mapRow[8]=-║·······║-║····║-║····║-║·······║-"
    set "mapRow[9]=-╚═════╗·║-╠═══+╚═╝+═══╣-║·╔═════╝-"
    set "mapRow[10]=-------║·║-║+++++++++++║-║·║-------"
    set "mapRow[11]=-══════╝·╚═╝+╔═══─═══╗+╚═╝·╚══════-"
    set "mapRow[12]=Tttttttt·++++║+++++++║++++·tttttttT"
    set "mapRow[13]=-══════╗·╔═╗+╚═══════╝+╔═╗·╔══════-"
    set "mapRow[14]=-------║·║-║+++++F+++++║-║·║-------"
    set "mapRow[15]=-╔═════╝·╚═╝+═══╦═╦═══+╚═╝·╚═════╗-"
    set "mapRow[16]=-║··············║-║··············║-"
    set "mapRow[17]=-║·╔═══╗·╔════╗·║-║·╔════╗·╔═══╗·║-"
    set "mapRow[18]=-║·╚═╗-║·╚════╝·╚═╝·╚════╝·║-╔═╝·║-"
    set "mapRow[19]=-║○··║-║·········P·········║-║··○║-"
    set "mapRow[20]=-╠═╗·║-║·╔═╗·╔═══════╗·╔═╗·║-║·╔═╣-"
    set "mapRow[21]=-╠═╝·╚═╝·║-║·╚══╗-╔══╝·║-║·╚═╝·╚═╣-"
    set "mapRow[22]=-║·······║-║····║-║····║-║·······║-"
    set "mapRow[23]=-║·╔═════╝-╚══╗·║-║·╔══╝-╚═════╗·║-"
    set "mapRow[24]=-║·╚══════════╝·╚═╝·╚══════════╝·║-"
    set "mapRow[25]=-║·······························║-"
    set "mapRow[26]=-╚═══════════════════════════════╝-"

    :: Auto-detect map dimensions from the actual map data
    call :ShowProgress "Auto-detecting map dimensions..." "1" "6"
    call :DetectMapDimensions
    call :SetGhostScatterCoordinates

    call :ShowProgress "Converting ASCII maze to game data structures..." "2" "6"
    call :ProcessMapData

    call :ShowProgress "Rendering visual maze layout..." "3" "6"
    call :DisplayMaze
    call :DisplayGhost

    call :ShowProgress "Analyzing intersections and creating navigation nodes..." "4" "6"
    call :NodeInitAndID
    call :DisplayRoadMap

    :: Stamp ghost cage tiles AFTER NodeInitAndID (prevents bitsumLookup overwriting)
    :: Tile 10 = ghost gate node (mode-sensitive: CHASE=pass through, other=force DOWN)
    :: Tiles 11-14 = absolute forced directions: 11=U, 12=R, 13=D, 14=L
    set /a "cageL=ghostGateX-1"
    set /a "cageC=ghostGateX"
    set /a "cageR=ghostGateX+1"
    set /a "cageY=ghostGateY+1"
    set /a "gateNodeY=ghostGateY-1"
    set "mazeMap[!cageC!,!gateNodeY!]=10"
    set "mazeMap[!cageC!,!ghostGateY!]=11"
    set "mazeMap[!cageL!,!cageY!]=12"
    set "mazeMap[!cageC!,!cageY!]=11"
    set "mazeMap[!cageR!,!cageY!]=14"

    call :ShowProgress "Processing special features (tunnels/teleports)..." "5" "6"
    call :PlaceTunnels
    call :PlaceTeleports

    call :ShowProgress "Building AI pathfinding network and exporting data..." "6" "6"
    call :StartPathing
    set "gateNode=!coord[%ghostGateX%,%gateNodeY%]!"
    call :SavePacMap
goto :eof

:DetectMapDimensions
    REM ═══════════════════════════════════════════════════════════════════════════════
    REM  AUTO-DETECT MAP DIMENSIONS
    REM ═══════════════════════════════════════════════════════════════════════════════
    REM  PURPOSE: Automatically determine MAP_WIDTH and MAP_HEIGHT from mapRow data
    REM  This makes the system flexible - just define the map and dimensions are calculated
    REM ═══════════════════════════════════════════════════════════════════════════════
    
    :: Find the height by counting mapRow entries
    set /a MAP_HEIGHT=0
    :count_height_loop
    if defined mapRow[!MAP_HEIGHT!] (
        set /a MAP_HEIGHT+=1
        goto :count_height_loop
    )
    
    :: Get width from the length of the first row
    set "testRow=!mapRow[0]!"
    set /a MAP_WIDTH=0
    :count_width_loop
    set "mapChar=!testRow:~%MAP_WIDTH%,1!"
    if "!mapChar!"=="" goto :width_done
    set /a MAP_WIDTH+=1
    goto :count_width_loop
    
    :width_done
    :: Display detected dimensions professionally
    call :SetCursorPosition 0 0 STATUS
    echo %BRIGHT_GREEN%╔════════════════════════════════════════════════════════════════════╗
    call :SetCursorPosition 0 1 STATUS
    echo %BRIGHT_GREEN%║%RESET% %GREEN%✓ Dimensions detected:%RESET% %BRIGHT_YELLOW%!MAP_WIDTH! x !MAP_HEIGHT!%RESET%                          %BRIGHT_GREEN%║
    call :SetCursorPosition 0 2 STATUS
    echo %BRIGHT_GREEN%╚════════════════════════════════════════════════════════════════════╝

    :: Update display offsets now that dimensions are known
    set /a MAZEMAP_OFFSET_X=MAP_OFFSET_X+MAP_WIDTH+3
    set /a MAZEMAP_OFFSET_Y=MAP_OFFSET_Y
    set /a PROGRESS_OFFSET_Y=MAP_OFFSET_Y+MAP_HEIGHT+2
goto :eof

:ProcessMapData
    set /a "process_end_y=!MAP_HEIGHT!-1"
    set /a "process_end_x=!MAP_WIDTH!-1"
    
    for /L %%y in (0,1,!process_end_y!) do (
        for /L %%x in (0,1,!process_end_x!) do ( 
            set "mapChar=!mapRow[%%y]:~%%x,1!"
            
            if "!mapChar!"=="%PELLET%" (
                set "map[%%x,%%y]=%PELLET%"
                set "mazeMap[%%x,%%y]=1"
                set "pelletData[%%x,%%y]=1"
                set /A "tempPelletCount+=1"
            ) else if "!mapChar!"=="%BLANK_VOID%" (
                set "map[%%x,%%y]= "
                set "mazeMap[%%x,%%y]=0"
                set "pelletData[%%x,%%y]=0"
            ) else if "!mapChar!"=="%BLANK_PATH%" (
                set "map[%%x,%%y]= "
                set "mazeMap[%%x,%%y]=1"
                set "pelletData[%%x,%%y]=0"
            ) else if "!mapChar!"=="%POWER_PELLET%" (
                set "map[%%x,%%y]=%POWER_PELLET%"
                set "mazeMap[%%x,%%y]=1"
                set "pelletData[%%x,%%y]=2"
                set "powerPellet[%%x,%%y]=1"
                set /A "tempPowerPelletCount+=1"
            ) else if "!mapChar!"=="%PACMAN_SPAWN%" (
                REM Set Pac-Man spawn location and treat as blank path
                set "map[%%x,%%y]=%BLANK_PATH%"
                set "mazeMap[%%x,%%y]=1"
                set "pelletData[%%x,%%y]=0"
                set /a "pacManSpawnX=%%x"
                set /a "pacManSpawnY=%%y"
            ) else if "!mapChar!"=="%FRUIT_SPAWN%" (
                REM Set Fruit spawn location and treat as blank path
                set "map[%%x,%%y]=%BLANK_PATH%"
                set "mazeMap[%%x,%%y]=1"
                set "pelletData[%%x,%%y]=0"
                set /a "fruitSpawnX=%%x"
                set /a "fruitSpawnY=%%y"
            ) else if "!mapChar!"=="%TUNNEL%" (
                set "map[%%x,%%y]=%TUNNEL%"
                set "mazeMap[%%x,%%y]=1"
                set "pelletData[%%x,%%y]=0"
                set "tunnelX[!tunnelCount!]=%%x"
                set "tunnelY[!tunnelCount!]=%%y"
                set /a tunnelCount+=1
            ) else if "!mapChar!"=="%TELEPORT%" (
                set "map[%%x,%%y]=%TELEPORT%"
                set "mazeMap[%%x,%%y]=9"
                set "pelletData[%%x,%%y]=0"
                set "teleportX[!teleportCount!]=%%x"
                set "teleportY[!teleportCount!]=%%y"
                set /a teleportCount+=1
            ) else if "!mapChar!"=="%GHOST_GATE%" (
                set "map[%%x,%%y]=%GHOST_GATE%"
                set "mazeMap[%%x,%%y]=1"
                set "pelletData[%%x,%%y]=0"
                set /a "ghostGateX=%%x"
                set /a "ghostGateY=%%y"
            ) else (
                set "map[%%x,%%y]=!mapChar!"
                set "mazeMap[%%x,%%y]=0"
                set "pelletData[%%x,%%y]=0"
            )
        )
    )
goto :eof

:NodeInitAndID
    set /A "end_x1=!MAP_WIDTH!-1"
    set /A "end_y1=!MAP_HEIGHT!-1"
    set /A "end_x2=!MAP_WIDTH!-2"
    set /A "end_y2=!MAP_HEIGHT!-2"
    set /A nodeIndex=0

    :: OPTIMIZATION: Pre-calculate boundary coordinates to avoid repeated variable expansion
    set /A "boundary_right=!MAP_WIDTH!-1"

    :: Set map boundaries
    for /L %%y in (0,1,%end_y1%) do (
        set "mazeMap[0,%%y]=0"
        set "mazeMap[!boundary_right!,%%y]=0"
    )

    :: Find potential nodes
    for /L %%y in (1,1,%end_y2%) do (
        for /L %%x in (1,1,%end_x2%) do (
            set "cellValue=!mazeMap[%%x,%%y]!"
            if "!cellValue!" NEQ "0" (
                call :GetSurroundingValues %%x %%y
            )
        )
    )
goto :eof

:DisplayMaze
    call :SetCursorPosition 0 -2 MAP
    echo          %BRIGHT_YELLOW%Visual Layout%RESET%                    %BRIGHT_CYAN%AI Navigation Grid%RESET%
    
    :: Calculate maze display boundaries
    set /a "maze_display_end_y=MAP_HEIGHT-1"
    set /a "maze_display_end_x=MAP_WIDTH-1"
    
    for /L %%y in (0,1,!maze_display_end_y!) do (   
        :: Position cursor at start of this maze row
        set /a "maze_cursor_y=MAP_OFFSET_Y+%%y"
        <nul set /p ".=%ESC%[!maze_cursor_y!;%MAP_OFFSET_X%H"
        
        :: Build colored maze row string for display and data storage
        set "mazeDisplayRow="
        set "mazeDataRow="
        set "sourceMapRow=!mapRow[%%y]!"
        
        :: Preprocess: replace - and + with spaces (metadata, not rendered)
        set "sourceMapRow=!sourceMapRow:-= !"
        set "sourceMapRow=!sourceMapRow:+= !"
        
        for /L %%x in (0,1,!maze_display_end_x!) do ( 
            set "currentChar=!sourceMapRow:~%%x,1!"
            :: Treat source placeholders as invisible regardless of terminal ANSI mapping
            if "!currentChar!"=="%BLANK_PATH%" set "currentChar= "
            if "!currentChar!"=="%BLANK_VOID%" set "currentChar= "
            
            :: Build colored display row and clean data row
            if "!currentChar!"=="%PELLET%" (
                set "mazeDisplayRow=!mazeDisplayRow!%PELLET_COLOR%%PELLET%"
                set "mazeDataRow=!mazeDataRow!%PELLET%"
            ) else if "!currentChar!"==" " (
                set "mazeDisplayRow=!mazeDisplayRow!%BLANK_PATH_COLOR% "
                set "mazeDataRow=!mazeDataRow! "
            ) else if "!currentChar!"=="%POWER_PELLET%" (
                set "mazeDisplayRow=!mazeDisplayRow!%POWER_PELLET_COLOR%%POWER_PELLET%"
                set "mazeDataRow=!mazeDataRow!%POWER_PELLET%"
            ) else if "!currentChar!"=="%PACMAN_SPAWN%" (
                set "mazeDisplayRow=!mazeDisplayRow!%BLANK_PATH_COLOR%%BLANK_PATH%"
                set "mazeDataRow=!mazeDataRow!%BLANK_PATH%"
            ) else if "!currentChar!"=="%FRUIT_SPAWN%" (
                set "mazeDisplayRow=!mazeDisplayRow!%BLANK_PATH_COLOR%%BLANK_PATH%"
                set "mazeDataRow=!mazeDataRow!%BLANK_PATH%"
            ) else if "!currentChar!"=="%TUNNEL%" (
                set "mazeDisplayRow=!mazeDisplayRow!%TUNNEL_COLOR%%TUNNEL%"
                set "mazeDataRow=!mazeDataRow!%TUNNEL%"
            ) else if "!currentChar!"=="%TELEPORT%" (
                set "mazeDisplayRow=!mazeDisplayRow!%TELEPORT_COLOR%%TELEPORT%"
                set "mazeDataRow=!mazeDataRow!%TELEPORT%"
            ) else if "!currentChar!"=="%GHOST_GATE%" (
                set "mazeDisplayRow=!mazeDisplayRow!%GHOST_GATE_COLOR%%GHOST_GATE%"
                set "mazeDataRow=!mazeDataRow!%GHOST_GATE%"
            ) else (
                set "mazeDisplayRow=!mazeDisplayRow!%WALL_COLOR%!currentChar!"
                set "mazeDataRow=!mazeDataRow!!currentChar!"
            )
        )
        
        :: Output complete colored maze row in single operation
        <nul set /p "=!mazeDisplayRow!"
        
        :: Store clean data row for SavePacMap function
        set "processedMapRow[%%y]=!mazeDataRow!"
    )
goto :eof


:DisplayRoadMap
    REM ═══════════════════════════════════════════════════════════════════════════════
    REM  AI NAVIGATION GRID DISPLAY - OPTIMIZED BATCH RENDERING
    REM ═══════════════════════════════════════════════════════════════════════════════
    REM  PURPOSE: Display the AI navigation grid (right side of screen)
    REM  
    REM  OPTIMIZATION: Instead of updating each character during analysis (945+ operations),
    REM  this function renders the entire AI navigation grid after analysis is complete using
    REM  batched row operations (27 operations) for dramatic speed improvement.
    REM
    REM  PROCESS:
    REM  1. For each row, position cursor at start of navigation grid area
    REM  2. Build complete colored row string with all road values and colors
    REM  3. Output entire row in single operation
    REM  4. Result: Same visual output, ~35x faster rendering
    REM ═══════════════════════════════════════════════════════════════════════════════
    
    set /a "road_display_end_x=MAP_WIDTH-1"
    set /a "road_display_end_y=MAP_HEIGHT-1"
    
    for /L %%y in (0,1,!road_display_end_y!) do (
        :: Position cursor at start of this road map row
        set /a "road_cursor_y=MAZEMAP_OFFSET_Y+%%y"
        <nul set /p ".=%ESC%[!road_cursor_y!;%MAZEMAP_OFFSET_X%H"
        
        :: Build complete colored row string (black zeros for walls)
        set "roadMapRow="
        for /L %%x in (0,1,!road_display_end_x!) do (
            set "roadValue=!mazeMap[%%x,%%y]!"
            if "!roadValue!" NEQ "0" (
                set "roadColor=!roadMapColor[%%x,%%y]!"
                :: Use default color if none was stored during analysis
                if not defined roadColor set "roadColor=%ORANGE2%"
                set "roadMapRow=!roadMapRow!!roadColor!!roadValue!"
            ) else (
                :: Display zeros in black to maintain alignment while being subtle
                set "roadMapRow=!roadMapRow!%ESC%[30m0"
            )
        )
        
        :: Output complete row in single operation for speed
        <nul set /p "=!roadMapRow!"
    )
goto :eof

:PlaceTunnels
    for /L %%i in (0,1,!tunnelCount!) do (
        set "mazeMap[!tunnelX[%%i]!,!tunnelY[%%i]!]=2"
        set /a "real_x=tunnelX[%%i]+MAZEMAP_OFFSET_X, real_y=tunnelY[%%i]+MAZEMAP_OFFSET_Y"
        <nul set /p ".=%ESC%[!real_y!;!real_x!H%TUNNEL_COLOR%2"
    )
goto :eof

:PlaceTeleports
    for /L %%i in (0,1,!teleportCount!) do (
        set "mazeMap[!teleportX[%%i]!,!teleportY[%%i]!]=9"
        set /a "real_x=teleportX[%%i]+MAZEMAP_OFFSET_X, real_y=teleportY[%%i]+MAZEMAP_OFFSET_Y"
        <nul set /p ".=%ESC%[!real_y!;!real_x!H%TELEPORT_COLOR%9"
    )
goto :eof

:StartPathing
    REM ═══════════════════════════════════════════════════════════════════════════════
    REM  PATHFINDING NETWORK BUILDER
    REM ═══════════════════════════════════════════════════════════════════════════════
    REM  PURPOSE: Build navigation network by connecting all major intersections (nodes)
    REM  
    REM  PROCESS OVERVIEW:
    REM  1. For each node (3+ way intersection), attempt to seek in all 4 directions
    REM  2. Follow paths until hitting another node, wall, or special zone  
    REM  3. Record connections and actual step distances between nodes
    REM  4. Result: Complete navigation graph for AI pathfinding
    REM
    REM  WHY THIS WORKS:
    REM  - Ghosts only need to make decisions at intersections (nodes)
    REM  - Between nodes, movement is just "follow the path"
    REM  - This creates optimal routing data: which nodes connect + real distances
    REM ═══════════════════════════════════════════════════════════════════════════════
    
    set "maxPathfindingSteps=20"
    
    REM Process all discovered nodes (stored from :GetSurroundingValues phase)
    for /L %%i in (1,1,%nodeIndex%) do (
        set "currentNodeIndex=%%i" & set "startX=!node[%%i,X]!" & set "startY=!node[%%i,Y]!"
        
        REM Try seeking in each direction from this node
        for %%E in (%ALL_DIRECTIONS%) do (
            REM Only seek if this direction hasn't been connected yet (-1 = unconnected)
            if "!node[%%i,%%E]!"=="-1" (
                set "direction=%%E"
                call :seek !startX! !startY! !direction! !maxPathfindingSteps!
            )
        )
    )
goto :eof



:SavePacMap
    set /a maxX=!MAP_WIDTH!-1
    set /a maxY=!MAP_HEIGHT!-1

    > "pacMap02.dat" (
        echo # MAP_VERSION=2.0_NEWPACCALLER_COMPATIBLE
        echo # MAP_NUMBER=1
        echo # MAP_WIDTH=!MAP_WIDTH!
        echo # MAP_HEIGHT=!MAP_HEIGHT!
        echo # TOTAL_PELLETS=!tempPelletCount!
        echo # TOTAL_POWER_PELLETS=!tempPowerPelletCount!
        echo # GENERATED_BY=!CONFIG_MODULE!
        echo # DIMENSIONS_AUTO_DETECTED=true
        echo # COMPATIBLE_WITH=NewPacCaller_Ghost_AI
        echo # SPAWN_POINTS_FROM_MAP=true
        echo.
    )

:: NEW FORMAT: Character-by-character display data (replaces [VISUAL])
:: as [processed by the ProcessMapData function
>> "pacMap02.dat" (
    echo [MAZE_DISPLAY_DATA]
    for /L %%y in (0,1,!maxY!) do (
        for /L %%x in (0,1,!maxX!) do (
            set "mapChar=!map[%%x,%%y]!"
            echo %%x,%%y,!mapChar!
        )
    )
    echo.
)

    :: Road map pathfinding data
    >> "pacMap02.dat" (
        echo [ROAD_MAP_DATA]
        for /L %%y in (0,1,!maxY!) do (
            for /L %%x in (0,1,!maxX!) do (
                set "val=!mazeMap[%%x,%%y]!"
                echo %%x,%%y,!val!
            )
        )
        echo.
    )

    :: Coordinate to node mapping
    >> "pacMap02.dat" (
        echo [COORDINATE_MAPPING]
        for /L %%n in (1,1,!nodeIndex!) do (
            set "nodeX=!node[%%n,X]!"
            set "nodeY=!node[%%n,Y]!"
            echo !nodeX!,!nodeY!,%%n
        )
        echo.
    )

    :: Node connections for pathfinding
    >> "pacMap02.dat" (
        echo [NODE_CONNECTIONS]
        for /L %%n in (1,1,!nodeIndex!) do (
            set "upNode=!node[%%n,U]!"
            if defined upNode if not "!upNode!"=="-1" if not "!upNode!"=="0" (
                echo %%n,U,!upNode!
            )

            set "leftNode=!node[%%n,L]!"
            if defined leftNode if not "!leftNode!"=="-1" if not "!leftNode!"=="0" (
                echo %%n,L,!leftNode!
            )

            set "downNode=!node[%%n,D]!"
            if defined downNode if not "!downNode!"=="-1" if not "!downNode!"=="0" (
                echo %%n,D,!downNode!
            )

            set "rightNode=!node[%%n,R]!"
            if defined rightNode if not "!rightNode!"=="-1" if not "!rightNode!"=="0" (
                echo %%n,R,!rightNode!
            )
        )
        echo.
    )

    :: Unified pellet data (both regular and power pellets)
    >> "pacMap02.dat" (
        echo [PELLETS]
        for /L %%y in (0,1,!maxY!) do (
            for /L %%x in (0,1,!maxX!) do (
                set "val=!pelletData[%%x,%%y]!"
                if "!val!" GTR "0" (
                    echo %%x,%%y,!val!
                )
            )
        )
        echo.
    )

    :: Spawn locations detected from map
    >> "pacMap02.dat" (
        echo [SPAWN_LOCATIONS]
        echo # Format: type,x,y
        echo # Ghost gate and spawn coordinates detected from map
        echo GHOST_GATE,!ghostGateX!,!ghostGateY!

        REM Ghost spawn coordinates (calculated relative to ghost gate)
        set /a "blinkyX=!ghostGateX!", "blinkyY=!ghostGateY!-1"
        set /a "pinkyX=!ghostGateX!", "pinkyY=!ghostGateY!+1"
        set /a "inkyX=!ghostGateX!-1", "inkyY=!ghostGateY!+1"
        set /a "clydeX=!ghostGateX!+1", "clydeY=!ghostGateY!+1"
        echo BLINKY_SPAWN,!blinkyX!,!blinkyY!
        echo PINKY_SPAWN,!pinkyX!,!pinkyY!
        echo INKY_SPAWN,!inkyX!,!inkyY!
        echo CLYDE_SPAWN,!clydeX!,!clydeY!

        echo GATE_NODE,!gateNode!

        REM Only use detected spawn coordinates from P and F markers in map
        if defined pacManSpawnX if !pacManSpawnX! GTR 0 (
            echo PACMAN_SPAWN,!pacManSpawnX!,!pacManSpawnY!
        )

        if defined fruitSpawnX if !fruitSpawnX! GTR 0 (
            echo FRUIT_SPAWN,!fruitSpawnX!,!fruitSpawnY!
        )
        echo.
    )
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
    
    :: Display scatter coordinates for verification
    call :SetCursorPosition 0 0 STATUS
    echo %BRIGHT_GREEN%╔════════════════════════════════════════════════════════════════════╗
    call :SetCursorPosition 0 1 STATUS
    echo %BRIGHT_GREEN%║%RESET% %GREEN%✓ Ghost scatter coordinates set:%RESET%                            %BRIGHT_GREEN%║
    call :SetCursorPosition 0 2 STATUS
    echo %BRIGHT_GREEN%║%RESET%   • Blinky: %YELLOW%(!Blinky[scatterX]!,!Blinky[scatterY]!)%RESET% Pinky: %YELLOW%(!Pinky[scatterX]!,!Pinky[scatterY]!)%RESET%                    %BRIGHT_GREEN%║
    call :SetCursorPosition 0 3 STATUS
    echo %BRIGHT_GREEN%║%RESET%   • Inky: %YELLOW%(!Inky[scatterX]!,!Inky[scatterY]!)%RESET% Clyde: %YELLOW%(!Clyde[scatterX]!,!Clyde[scatterY]!)%RESET%                        %BRIGHT_GREEN%║
    call :SetCursorPosition 0 4 STATUS
    echo %BRIGHT_GREEN%╚════════════════════════════════════════════════════════════════════╝
goto :eof

:ShowCompletion
    call :SetCursorPosition 0 0 STATUS
    echo %BRIGHT_GREEN%╔════════════════════════════════════════════════════════════════════╗
    echo %BRIGHT_GREEN%║%RESET%                    %BRIGHT_YELLOW%✓ GENERATION COMPLETED%RESET%                     %BRIGHT_GREEN%║
    echo %BRIGHT_GREEN%╠════════════════════════════════════════════════════════════════════╣
    echo %BRIGHT_GREEN%║%RESET% %CYAN%Results:%RESET%                                                        %BRIGHT_GREEN%║
    echo %BRIGHT_GREEN%║%RESET%   • Dimensions: %YELLOW%!MAP_WIDTH! x !MAP_HEIGHT!%RESET%                                %BRIGHT_GREEN%║
    echo %BRIGHT_GREEN%║%RESET%   • Pellets: %YELLOW%!tempPelletCount!%RESET% regular, %YELLOW%!tempPowerPelletCount!%RESET% power                        %BRIGHT_GREEN%║
    echo %BRIGHT_GREEN%║%RESET%   • Navigation Nodes: %YELLOW%!nodeIndex!%RESET%                                %BRIGHT_GREEN%║
    echo %BRIGHT_GREEN%║%RESET%   • Spawns: Pac-Man%YELLOW%(!pacManSpawnX!,!pacManSpawnY!)%RESET% Fruit%YELLOW%(!fruitSpawnX!,!fruitSpawnY!)%RESET%        %BRIGHT_GREEN%║
    echo %BRIGHT_GREEN%╠════════════════════════════════════════════════════════════════════╣
    echo %BRIGHT_GREEN%║%RESET% %GREEN%✓ Export:%RESET% %CYAN%pacMap02.dat%RESET% ready for game engine              %BRIGHT_GREEN%║
    echo %BRIGHT_GREEN%╚════════════════════════════════════════════════════════════════════╝
    
    call :SetCursorPosition 0 !MAP_HEIGHT! MAP
    echo.
    echo %GRAY%Press any key to continue...
goto :eof

:SetCursorPosition
set "x=%~1"
set "y=%~2"
set "element=%~3"

if "%element%"=="MAP" (
    set "offset_x=%MAP_OFFSET_X%"
    set "offset_y=%MAP_OFFSET_Y%"
) else if "%element%"=="mazeMap" (
    set "offset_x=%MAZEMAP_OFFSET_X%"
    set "offset_y=%MAZEMAP_OFFSET_Y%"
) else if "%element%"=="STATUS" (
    set "offset_x=%STATUS_OFFSET_X%"
    set "offset_y=%STATUS_OFFSET_Y%"
) else if "%element%"=="PROGRESS" (
    set "offset_x=%PROGRESS_OFFSET_X%"
    set "offset_y=%PROGRESS_OFFSET_Y%"
) else if "%element%"=="ABSOLUTE" (
    set "offset_x=0"
    set "offset_y=0"
) else (
    set "offset_x=0"
    set "offset_y=0"
)

set /a "real_x=offset_x+x"
set /a "real_y=offset_y+y"
<nul set /p ".=%ESC%[%real_y%;%real_x%H"
goto :eof

:GetSurroundingValues
    REM  NODE IDENTIFICATION & ROAD VALUE CALCULATION
    REM  PURPOSE: Analyze each position to determine pathfinding value and create nodes
    REM  BITSUM ENCODING: U=1, R=2, D=4, L=8 (binary flags)

    set /a "testPath_X=%1, testPath_Y=%2"
    set /a "testPath_X_left=testPath_X-1, testPath_X_right=testPath_X+1"
    set /a "testPath_Y_up=testPath_Y-1, testPath_Y_down=testPath_Y+1"

    set /a count=0, bitsum=0

    set "cellValue=!mazeMap[%testPath_X%,%testPath_Y_up%]!"
    if !cellValue! NEQ 0 set /a "count+=1, bitsum+=1"

    set "cellValue=!mazeMap[%testPath_X_left%,%testPath_Y%]!"
    if !cellValue! NEQ 0 set /a "count+=1, bitsum+=8"

    set "cellValue=!mazeMap[%testPath_X%,%testPath_Y_down%]!"
    if !cellValue! NEQ 0 set /a "count+=1, bitsum+=4"

    set "cellValue=!mazeMap[%testPath_X_right%,%testPath_Y%]!"
    if !cellValue! NEQ 0 set /a "count+=1, bitsum+=2"

    set "pathfindingValue=!bitsumLookup[%bitsum%]!"
    if "!pathfindingValue!"=="" set "pathfindingValue=1"

    set "mazeMap[%testPath_X%,%testPath_Y%]=!pathfindingValue!"

    if !count! EQU 4 ( set "color=%BLUE%"
    ) else if !count! EQU 3 ( set "color=%GREEN%"
    ) else ( set "color=%ORANGE2%" )

    set "roadMapColor[%testPath_X%,%testPath_Y%]=!color!"

    if !count! GEQ 3 (
      set /A nodeIndex+=1
      set "node[!nodeIndex!,X]=%testPath_X%" & set "node[!nodeIndex!,Y]=%testPath_Y%"
      set "node[!nodeIndex!,U]=-1" & set "node[!nodeIndex!,L]=-1" & set "node[!nodeIndex!,D]=-1" & set "node[!nodeIndex!,R]=-1"
      set "node[!nodeIndex!,distU]=999" & set "node[!nodeIndex!,distL]=999" & set "node[!nodeIndex!,distD]=999" & set "node[!nodeIndex!,distR]=999"
      set "coord[%testPath_X%,%testPath_Y%]=!nodeIndex!"
      if !bitsum! EQU 7  set "node[!nodeIndex!,L]=0"
      if !bitsum! EQU 11 set "node[!nodeIndex!,D]=0"
      if !bitsum! EQU 13 set "node[!nodeIndex!,R]=0"
      if !bitsum! EQU 14 set "node[!nodeIndex!,U]=0"
    )
goto :eof

:seek
    set "currentX=%~1"
    set "currentY=%~2"
    set "direction=%~3"
    set "originalDirection=!direction!"
    set "moveCount=0"
    set "startNodeIndex=!currentNodeIndex!"

    if "!direction!"=="U" ( set "pathColor=%DIR_UP_COLOR%"
    ) else if "!direction!"=="L" ( set "pathColor=%DIR_LEFT_COLOR%"
    ) else if "!direction!"=="D" ( set "pathColor=%DIR_DOWN_COLOR%"
    ) else if "!direction!"=="R" ( set "pathColor=%DIR_RIGHT_COLOR%" )

:seek_loop
    if !moveCount! GTR 20 exit /b

    set /a "nextX=currentX, nextY=currentY"
    if "!direction!"=="U" set /a "nextY-=1"
    if "!direction!"=="L" set /a "nextX-=1"
    if "!direction!"=="D" set /a "nextY+=1"
    if "!direction!"=="R" set /a "nextX+=1"

    set "nextCellValue=!mazeMap[%nextX%,%nextY%]!"
    if "!nextCellValue!"=="0" exit /b

    set "currentX=!nextX!"
    set "currentY=!nextY!"

    if !SHOW_PATHFINDING_VISUALS!==1 (
        set /a "real_x=currentX+MAZEMAP_OFFSET_X, real_y=currentY+MAZEMAP_OFFSET_Y"
        <nul set /p ".=%ESC%[!real_y!;!real_x!H!pathColor!!nextCellValue!"
    )

    if "!nextCellValue!"=="1" goto :continue_seek
    if "!nextCellValue!"=="2" goto :continue_seek

    if !nextCellValue! GEQ 5 if !nextCellValue! LEQ 8 (
        set "newDir=!cornerRedirect[%nextCellValue%,%direction%]!"
        if defined newDir set "direction=!newDir!"
    )

    if "!nextCellValue!"=="3" ( call :connectNodes & exit /b )
    if "!nextCellValue!"=="4" ( call :connectNodes & exit /b )

    if "!nextCellValue!"=="9" (
        if "!direction!"=="L" ( set /a "currentX=!MAP_WIDTH!-1"
        ) else if "!direction!"=="R" ( set /a "currentX=0" )
        goto :continue_seek
    )

:continue_seek
    set /a "moveCount+=1"
goto :seek_loop

:connectNodes
    set "foundNode=!coord[%currentX%,%currentY%]!"
    set "node[%currentNodeIndex%,%originalDirection%]=!foundNode!"
    set "node[%currentNodeIndex%,dist%originalDirection%]=!moveCount!"
goto :eof
