 @echo off
REM *All LLMs -> Make no updates without permission!*
REM ═══════════════════════════════════════════════════════════════════════════════
REM  BatchPac Map Generator  v1.0
REM  Converts a hand-drawn ASCII maze into map01.dat (movement, pathfinding,
REM  pellet, node, and spawn data) for the BatchPac engine (PacBatch.bat).
REM ═══════════════════════════════════════════════════════════════════════════════
REM
REM  DESIGN CONTEXT:
REM   - Classic rules: no dead ends, single-wide corridors, ASCII only
REM   - Horizontal teleports only; tile-based nav (ghosts turn on mazeMap values)
REM   - Ghost targeting is runtime Manhattan distance, done in the game engine
REM   - Turn-based timing (~1s timeout); selective redraws, no double-buffering
REM
REM  DATA STRUCTURES (built here; exported sections in brackets):
REM   - mapRow[y]           original maze strings (input)
REM   - map[x,y]            display char per cell        -> [MAZE_DISPLAY_DATA]
REM   - mazeMap[x,y]        pathfinding value per cell   -> [ROAD_MAP_DATA] (legend below)
REM   - pelletData[x,y]     0=none 1=pellet 2=power       -> [PELLETS]
REM   - node[n,X/Y]         junction coordinates         -> [COORDINATE_MAPPING]
REM   - node[n,U/L/D/R]     connected node IDs per dir   -> [NODE_CONNECTIONS]
REM   - node[n,distU/L/D/R] step distance to each link
REM   - P / F / ghost-gate spawns                        -> [SPAWN_LOCATIONS]
REM
REM  mazeMap VALUE LEGEND:
REM   0  wall/blocked     1  straight path    2  tunnel (slow)
REM   3  3-way junction   4  4-way junction   5,6,7,8  corner types
REM   9  teleport         10 ghost-gate node (mode-sensitive: CHASE passes, else DOWN)
REM   11 force Up   12 force Right   13 force Down   14 force Left   (scripted cage tiles)
REM
REM  PATHFINDING:
REM   - Junctions (3+ connections) become nodes; corridors between them are walked
REM   - Records node-to-node links and real step distances; stops at teleports
REM
REM  INPUT TOKENS:
REM   - P = Pacman spawn, F = fruit spawn (become walkable path; coords saved)
REM   - t = tunnel (mazeMap 2), T = teleport (mazeMap 9); left T <-> rightmost t
REM
REM  NOT MODELED (pixel / sub-turn detail that does not fit a tile + turn-based engine):
REM   - Per-pellet eating pauses, pixel-level cornering, diagonal speed boosts
REM ═══════════════════════════════════════════════════════════════════════════════

CHCP 65001
@echo off
setlocal enabledelayedexpansion

:: ╔════════════════════════════════════════════╗
:: ║             Configuration Load             ║
:: ╚════════════════════════════════════════════╝
:: Load all configuration values from PacConfig.bat
call PacConfig.bat
if errorlevel 1 (
    echo ERROR: Could not load configuration from PacConfig.bat
    pause
    exit /b 1
)

:: Verify configuration loaded properly
if not defined PACMAN_CONFIG_LOADED (
    echo ERROR: Configuration validation failed - PACMAN_CONFIG_LOADED not set
    pause
    exit /b 1
)

:: ╔════════════════════════════════════════════╗
:: ║             Main Program Flow              ║
:: ╚════════════════════════════════════════════╝
call :InitializeVariables
call :SetupDisplay
call :InitializeAndDrawMap

call :ShowCompletion
pause
exit /b 0

:: ╔════════════════════════════════════════════╗
:: ║               Core Functions               ║
:: ╚════════════════════════════════════════════╝

:SetupDisplay
:: ═══ Setup Display ═══════════════════════════════════════════════════════════
    :: Set up display settings (now handled in PacConfig.bat, but can override)
    cls
goto :eof

:ShowProgress
:: ═══ Show Progress ═══════════════════════════════════════════════════════════
    set "message=%~1"
    set "step=%~2"
    set "total=%~3"
    <nul set /p ".=%ESC%[!ROW_STATUS!;%MAP_OFFSET_X%H%ESC%[K%CYAN%Step !step!/!total!: !message!%RESET%"
goto :eof

:InitializeVariables
:: ═══ Initialize Variables ════════════════════════════════════════════════════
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
        echo ERROR: PACMAN_SPAWN not defined in PacConfig.bat
        set "PACMAN_SPAWN=P"
        echo Using fallback: P
    )
    if not defined FRUIT_SPAWN (
        echo ERROR: FRUIT_SPAWN not defined in PacConfig.bat  
        set "FRUIT_SPAWN=F"
        echo Using fallback: F
    )
    
    :: Movement constants for pathfinding
    set "DIR_UP=U"
    set "DIR_DOWN=D"
    set "DIR_LEFT=L"
    set "DIR_RIGHT=R"
    set "ALL_DIRECTIONS=%DIR_UP% %DIR_LEFT% %DIR_DOWN% %DIR_RIGHT%"
    
    :: Direction colors now sourced from PacConfig (UP_COLOR/LEFT_COLOR/DOWN_COLOR/RIGHT_COLOR)
    REM set "DIR_UP_COLOR=%YELLOW%"
    REM set "DIR_LEFT_COLOR=%GREEN%"
    REM set "DIR_DOWN_COLOR=%RED%"
    REM set "DIR_RIGHT_COLOR=%BLUE%"

    :: Flat wall color for the generator preview only — the game itself draws walls
    :: with a 9-zone gradient (PacBatch). Arcade maze blue #2121FF.
    set "WALL_COLOR=%ESC%[38;2;33;33;255m"
    
    :: Map generation parsing elements — walkable + and void - shown faint in the preview
    set "BLANK_PATH=+"
    set "BLANK_VOID=-"
    :: Dim gray so the walkable/void layout is faintly visible (generator preview only)
    set "BLANK_PATH_COLOR=%ESC%[38;2;25;25;25m"
    set "BLANK_VOID_COLOR=%ESC%[38;2;25;25;25m"

    :: Tunnel / teleport — dim violet (preview only; PacConfig draws them black)
    set "TUNNEL_COLOR=%ESC%[38;2;50;0;50m"
    set "TELEPORT_COLOR=%ESC%[38;2;75;0;75m"
    
    :: ── Bitsum-to-PathValue Lookup Table ─────────────────────────────────────
    :: Replaces ~15 conditional checks per maze position with single array access
    :: Each maze position scanned in 4 directions (Up/Right/Down/Left) to create bitsum:
    ::   - Up connection    = 1 (binary: 0001)
    ::   - Right connection = 2 (binary: 0010)
    ::   - Down connection  = 4 (binary: 0100)
    ::   - Left connection  = 8 (binary: 1000)
    :: EXAMPLE: Position with Up+Right paths = bitsum 3 (1+2) → maps to corner value 5
    :: Uses more memory but ~10x faster than conditional logic per position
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
    
    :: ── Corner Navigation Lookup Tables ──────────────────────────────────────
    :: Replaces nested if-statements with direct array access
    :: When pathfinding encounters corners (values 5-8), instantly redirects direction
    :: FORMAT: cornerRedirect[cornerValue,currentDirection] = newDirection
    :: Pre-calculated logic is faster but uses more memory for edge cases
    set "cornerRedirect[5,D]=R" & set "cornerRedirect[5,L]=U"  & REM Up+Right corner
    set "cornerRedirect[6,U]=R" & set "cornerRedirect[6,L]=D"  & REM Right+Down corner  
    set "cornerRedirect[7,D]=L" & set "cornerRedirect[7,R]=U"  & REM Down+Left corner
    set "cornerRedirect[8,U]=L" & set "cornerRedirect[8,R]=D"  & REM Up+Left corner
goto :eof

:DisplayGhost
:: ═══ Display Ghost ═══════════════════════════════════════════════════════════
    REM Calculate ghost spawn positions using temporary variables (relative to ghost gate)
    set /a "tempBlinkyX=!ghostGateX!"      & set /a "tempBlinkyY=!ghostGateY!-1"
    set /a "tempPinkyX=!ghostGateX!"       & set /a "tempPinkyY=!ghostGateY!+1"  
    set /a "tempInkyX=!ghostGateX!-1"      & set /a "tempInkyY=!ghostGateY!+1"
    set /a "tempClydeX=!ghostGateX!+1"     & set /a "tempClydeY=!ghostGateY!+1"
    
    REM Draw ghosts on visual maze using temporary positions
    call :SetCursorPosition !tempBlinkyX! !tempBlinkyY! MAP
    <nul set /p "=%BLINKY_COLOR%!Blinky[char]!"
    
    call :SetCursorPosition !tempPinkyX! !tempPinkyY! MAP  
    <nul set /p "=%PINKY_COLOR%!Pinky[char]!"
    
    call :SetCursorPosition !tempInkyX! !tempInkyY! MAP
    <nul set /p "=%INKY_COLOR%!Inky[char]!"
    
    call :SetCursorPosition !tempClydeX! !tempClydeY! MAP
    <nul set /p "=%CLYDE_COLOR%!Clyde[char]!"
    
    REM Draw fruit at spawn location (if coordinates were found in map)
    if defined fruitSpawnX if !fruitSpawnX! GTR 0 (
        call :SetCursorPosition !fruitSpawnX! !fruitSpawnY! MAP
        <nul set /p "=!fruitColor[0]!!fruitChar[0]!"
    )
    
    REM Draw Pacman at spawn location (if coordinates were found in map)
    if defined pacManSpawnX if !pacManSpawnX! GTR 0 (
        call :SetCursorPosition !pacManSpawnX! !pacManSpawnY! MAP
        <nul set /p "=!PacMan[color]!!PacMan[char]!"
    )
goto :eof

:InitializeAndDrawMap
:: ═══ Initialize And Draw Map ═════════════════════════════════════════════════
    :: Define the map layout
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
    call :DetectMapDimensions
    call :SetGhostScatterCoordinates

    call :ShowProgress "Converting ASCII maze to game data structures..." "1" "5"
    call :ProcessMapData

    call :ShowProgress "Rendering visual maze layout..." "2" "5"
    call :DisplayMaze
    call :DisplayGhost

    call :ShowProgress "Analyzing intersections and creating navigation nodes..." "3" "5"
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

    call :ShowProgress "Processing special features (tunnels/teleports)..." "4" "5"
    call :PlaceTunnels
    call :PlaceTeleports

    call :ShowProgress "Building AI pathfinding network and exporting data..." "5" "5"
    call :StartPathing
    set "gateNode=!coord[%ghostGateX%,%gateNodeY%]!"
    call :SavePacMap
goto :eof

:DetectMapDimensions
:: ═══ Detect Map Dimensions ═══════════════════════════════════════════════════
    REM  PURPOSE: Automatically determine MAP_WIDTH and MAP_HEIGHT from mapRow data
    REM  This makes the system flexible - just define the map and dimensions are calculated
    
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
    :: Display offsets, plus bottom status-panel rows. Maze fills rows
    :: MAP_OFFSET_Y..MAP_OFFSET_Y+MAP_HEIGHT-1; the next row is left blank, panel follows.
    set /a "MAZEMAP_OFFSET_X=MAP_OFFSET_X+MAP_WIDTH+3"
    set /a "MAZEMAP_OFFSET_Y=MAP_OFFSET_Y"
    set /a "ROW_TITLE=MAP_OFFSET_Y+MAP_HEIGHT+1"
    set /a "ROW_STATUS=ROW_TITLE+1"
    set /a "ROW_INFO=ROW_TITLE+2"
    set /a "ROW_DONE=ROW_TITLE+3"
    <nul set /p ".=%ESC%[!ROW_TITLE!;%MAP_OFFSET_X%H%ESC%[K%BRIGHT_YELLOW%BatchPac Map Generator v1.0%RESET%"
goto :eof

:ProcessMapData
:: ═══ Process Map Data ════════════════════════════════════════════════════════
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
                REM Set Pacman spawn location and treat as blank path
                REM Serialize as a literal space, matching every other walkable blank.
                set "map[%%x,%%y]= "
                set "mazeMap[%%x,%%y]=1"
                set "pelletData[%%x,%%y]=0"
                set /a "pacManSpawnX=%%x"
                set /a "pacManSpawnY=%%y"
            ) else if "!mapChar!"=="%FRUIT_SPAWN%" (
                REM Set Fruit spawn location and treat as blank path
                REM Serialize as a literal space, matching every other walkable blank.
                set "map[%%x,%%y]= "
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
:: ═══ Node Init And ID ════════════════════════════════════════════════════════
    set /A "end_x1=!MAP_WIDTH!-1"
    set /A "end_y1=!MAP_HEIGHT!-1"
    set /A "end_x2=!MAP_WIDTH!-2"
    set /A "end_y2=!MAP_HEIGHT!-2"
    set /A nodeIndex=0

    :: Pre-calculate boundary coordinates to avoid repeated variable expansion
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
:: ═══ Display Maze ════════════════════════════════════════════════════════════
    call :SetCursorPosition 0 -1 MAP
    echo          %BRIGHT_YELLOW%Visual Layout%RESET%                    %BRIGHT_CYAN%AI Navigation Grid%RESET%
    
    :: Calculate maze display boundaries
    set /a "maze_display_end_y=MAP_HEIGHT-1"
    set /a "maze_display_end_x=MAP_WIDTH-1"
    
    for /L %%y in (0,1,!maze_display_end_y!) do (   
        :: Position cursor at start of this maze row
        set /a "maze_cursor_y=MAP_OFFSET_Y+%%y"
        <nul set /p ".=%ESC%[!maze_cursor_y!;%MAP_OFFSET_X%H"
        
        :: Build colored maze row string for display
        set "mazeDisplayRow="
        set "sourceMapRow=!mapRow[%%y]!"

        for /L %%x in (0,1,!maze_display_end_x!) do (
            set "currentChar=!sourceMapRow:~%%x,1!"
            
            :: Build colored display row
            if "!currentChar!"=="%PELLET%" (
                set "mazeDisplayRow=!mazeDisplayRow!%PEACH_WHITE%%PELLET%"
            ) else if "!currentChar!"=="%BLANK_PATH%" (
                set "mazeDisplayRow=!mazeDisplayRow!%BLANK_PATH_COLOR%%BLANK_PATH%"
            ) else if "!currentChar!"=="%BLANK_VOID%" (
                set "mazeDisplayRow=!mazeDisplayRow!%BLANK_VOID_COLOR%%BLANK_VOID%"
            ) else if "!currentChar!"=="%POWER_PELLET%" (
                set "mazeDisplayRow=!mazeDisplayRow!%PEACH_WHITE%%POWER_PELLET%"
            ) else if "!currentChar!"=="%PACMAN_SPAWN%" (
                set "mazeDisplayRow=!mazeDisplayRow!%BLANK_PATH_COLOR%%BLANK_PATH%"
            ) else if "!currentChar!"=="%FRUIT_SPAWN%" (
                set "mazeDisplayRow=!mazeDisplayRow!%BLANK_PATH_COLOR%%BLANK_PATH%"
            ) else if "!currentChar!"=="%TUNNEL%" (
                set "mazeDisplayRow=!mazeDisplayRow!%TUNNEL_COLOR%%TUNNEL%"
            ) else if "!currentChar!"=="%TELEPORT%" (
                set "mazeDisplayRow=!mazeDisplayRow!%TELEPORT_COLOR%%TELEPORT%"
            ) else if "!currentChar!"=="%GHOST_GATE%" (
                set "mazeDisplayRow=!mazeDisplayRow!%PEACH_WHITE%%GHOST_GATE%"
            ) else (
                set "mazeDisplayRow=!mazeDisplayRow!%WALL_COLOR%!currentChar!"
            )
        )
        
        :: Output complete colored maze row in single operation
        <nul set /p "=!mazeDisplayRow!"
    )
goto :eof


:DisplayRoadMap
:: ═══ Display Road Map ════════════════════════════════════════════════════════
    REM  PURPOSE: Display the AI navigation grid (right side of screen)
    REM
    REM  Instead of updating each character during analysis (945+ operations),
    REM  this function renders the entire AI navigation grid after analysis is complete using
    REM  batched row operations (27 operations) for dramatic speed improvement.
    REM
    REM  PROCESS:
    REM  1. For each row, position cursor at start of navigation grid area
    REM  2. Build complete colored row string with all road values and colors
    REM  3. Output entire row in single operation
    REM  4. Result: Same visual output, ~35x faster rendering
    
    set /a "road_display_end_x=MAP_WIDTH-1"
    set /a "road_display_end_y=MAP_HEIGHT-1"
    
    for /L %%y in (0,1,!road_display_end_y!) do (
        :: Position cursor at start of this road map row
        set /a "road_cursor_y=MAZEMAP_OFFSET_Y+%%y"
        <nul set /p ".=%ESC%[!road_cursor_y!;%MAZEMAP_OFFSET_X%H"
        
        :: Build complete colored row string - blank cells for walls
        set "roadMapRow="
        for /L %%x in (0,1,!road_display_end_x!) do (
            set "roadValue=!mazeMap[%%x,%%y]!"
            if "!roadValue!" NEQ "0" (
                set "roadColor=!roadMapColor[%%x,%%y]!"
                :: Use default color if none was stored during analysis
                if not defined roadColor set "roadColor=%ORANGE2%"
                set "roadMapRow=!roadMapRow!!roadColor!!roadValue!"
            ) else (
                :: Walls: blank cell; ESC prefix avoids set /p stripping a leading space
                set "roadMapRow=!roadMapRow!%ESC%[30m "
            )
        )
        
        :: Output complete row in single operation for speed
        <nul set /p "=!roadMapRow!"
    )
goto :eof

:PlaceTunnels
:: ═══ Place Tunnels ═══════════════════════════════════════════════════════════
    :: tunnelCount is the NUMBER of tunnels; entries live at indices 0..count-1.
    set /a "lastTunnel=tunnelCount-1"
    for /L %%i in (0,1,!lastTunnel!) do (
        set "mazeMap[!tunnelX[%%i]!,!tunnelY[%%i]!]=2"
        set /a "real_x=tunnelX[%%i]+MAZEMAP_OFFSET_X, real_y=tunnelY[%%i]+MAZEMAP_OFFSET_Y"
        <nul set /p ".=%ESC%[!real_y!;!real_x!H%TUNNEL_COLOR%2"
    )
goto :eof

:PlaceTeleports
:: ═══ Place Teleports ═════════════════════════════════════════════════════════
    :: teleportCount is the NUMBER of teleports; entries live at indices 0..count-1.
    set /a "lastTeleport=teleportCount-1"
    for /L %%i in (0,1,!lastTeleport!) do (
        set "mazeMap[!teleportX[%%i]!,!teleportY[%%i]!]=9"
        set /a "real_x=teleportX[%%i]+MAZEMAP_OFFSET_X, real_y=teleportY[%%i]+MAZEMAP_OFFSET_Y"
        <nul set /p ".=%ESC%[!real_y!;!real_x!H%TELEPORT_COLOR%9"
    )
goto :eof

:StartPathing
:: ═══ Start Pathing ═══════════════════════════════════════════════════════════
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
:: ═══ Save Pac Map ════════════════════════════════════════════════════════════
    set /a maxX=!MAP_WIDTH!-1
    set /a maxY=!MAP_HEIGHT!-1

    > "map01.dat" (
        echo # MAP_VERSION=BatchPac_1.0
        echo # MAP_NUMBER=1
        echo # MAP_WIDTH=!MAP_WIDTH!
        echo # MAP_HEIGHT=!MAP_HEIGHT!
        echo # TOTAL_PELLETS=!tempPelletCount!
        echo # TOTAL_POWER_PELLETS=!tempPowerPelletCount!
        echo # GENERATED_BY=!CONFIG_MODULE!
        echo # DIMENSIONS_AUTO_DETECTED=true
        echo # COMPATIBLE_WITH=BatchPac_1.0
        echo # SPAWN_POINTS_FROM_MAP=true
        echo.
    )

:: Character-by-character display data, as processed by the ProcessMapData function
>> "map01.dat" (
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
    >> "map01.dat" (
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
    >> "map01.dat" (
        echo [COORDINATE_MAPPING]
        for /L %%n in (1,1,!nodeIndex!) do (
            set "nodeX=!node[%%n,X]!"
            set "nodeY=!node[%%n,Y]!"
            echo !nodeX!,!nodeY!,%%n
        )
        echo.
    )

    :: Node connections for pathfinding
    >> "map01.dat" (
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
    >> "map01.dat" (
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
    >> "map01.dat" (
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
:: ═══ Set Ghost Scatter Coordinates ═══════════════════════════════════════════
    REM  PURPOSE: Set scatter target corners for each ghost based on map dimensions
    REM  USAGE: Called after MAP_WIDTH and MAP_HEIGHT are determined
    REM
    REM  SCATTER TARGETS (authentic Pacman behavior):
    REM  - Blinky: Top-right corner (aggressive, stays close to exit)
    REM  - Pinky: Top-left corner (ambush from opposite side)
    REM  - Inky: Bottom-right corner (patrol lower right area)
    REM  - Clyde: Bottom-left corner (patrol lower left area)
    
    set /a "Blinky[scatterX]=MAP_WIDTH-1" & set /a "Blinky[scatterY]=1"
    set /a "Pinky[scatterX]=1" & set /a "Pinky[scatterY]=1"
    set /a "Inky[scatterX]=MAP_WIDTH-1" & set /a "Inky[scatterY]=MAP_HEIGHT-1"
    set /a "Clyde[scatterX]=1" & set /a "Clyde[scatterY]=MAP_HEIGHT-1"
    
    :: One-line summary on the info row (boxless)
    <nul set /p ".=%ESC%[!ROW_INFO!;%MAP_OFFSET_X%H%ESC%[K%CYAN%Map !MAP_WIDTH!x!MAP_HEIGHT!   scatter B(!Blinky[scatterX]!,!Blinky[scatterY]!) P(!Pinky[scatterX]!,!Pinky[scatterY]!) I(!Inky[scatterX]!,!Inky[scatterY]!) C(!Clyde[scatterX]!,!Clyde[scatterY]!)%RESET%"
goto :eof

:ShowCompletion
:: ═══ Show Completion ═════════════════════════════════════════════════════════
    set /a "ROW_PROMPT=ROW_DONE+1"
    <nul set /p ".=%ESC%[!ROW_STATUS!;%MAP_OFFSET_X%H%ESC%[K%GREEN%Done.%RESET%"
    <nul set /p ".=%ESC%[!ROW_DONE!;%MAP_OFFSET_X%H%ESC%[K%CYAN%Saved map01.dat   pellets !tempPelletCount! (+!tempPowerPelletCount! power)   nodes !nodeIndex!%RESET%"
    <nul set /p ".=%ESC%[!ROW_PROMPT!;1H"
goto :eof

:SetCursorPosition
:: ═══ Set Cursor Position ═════════════════════════════════════════════════════
set "x=%~1"
set "y=%~2"
set "element=%~3"

if "%element%"=="MAP" (
    set "offset_x=%MAP_OFFSET_X%"
    set "offset_y=%MAP_OFFSET_Y%"
) else if "%element%"=="STATUS" (
    set "offset_x=%STATUS_OFFSET_X%"
    set "offset_y=%STATUS_OFFSET_Y%"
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
:: ═══ Get Surrounding Values ══════════════════════════════════════════════════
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
:: ═══ Seek ════════════════════════════════════════════════════════════════════
    set "currentX=%~1"
    set "currentY=%~2"
    set "direction=%~3"
    set "maxSteps=%~4"
    if not defined maxSteps set "maxSteps=20"
    set "originalDirection=!direction!"
    set "moveCount=0"
    set "startNodeIndex=!currentNodeIndex!"

    if "!direction!"=="U" ( set "pathColor=%UP_COLOR%"
    ) else if "!direction!"=="L" ( set "pathColor=%LEFT_COLOR%"
    ) else if "!direction!"=="D" ( set "pathColor=%DOWN_COLOR%"
    ) else if "!direction!"=="R" ( set "pathColor=%RIGHT_COLOR%" )

:seek_loop
:: ═══ Seek Loop ═══════════════════════════════════════════════════════════════
    if !moveCount! GTR !maxSteps! exit /b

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
:: ═══ Continue Seek ═══════════════════════════════════════════════════════════
    set /a "moveCount+=1"
goto :seek_loop

:connectNodes
:: ═══ Connect Nodes ═══════════════════════════════════════════════════════════
    set "foundNode=!coord[%currentX%,%currentY%]!"
    set "node[%currentNodeIndex%,%originalDirection%]=!foundNode!"
    set "node[%currentNodeIndex%,dist%originalDirection%]=!moveCount!"
goto :eof
