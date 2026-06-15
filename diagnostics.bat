@echo off
setlocal EnableDelayedExpansion

:: Diagnostics panel - called each game loop
:: Inherits all variables from NewPacRunO.bat (ESC, colors, positions, timers)
:: Uses raw ANSI positioning - no dependency on parent labels

set /a "col=INFO_OFFSET_X"
set /a "baseRow=INFO_OFFSET_Y+5"


:: Phase info
set /a "r=baseRow"
<nul set /p ".=%ESC%[!r!;!col!H%ESC%[K%WHITE%Phase: !globalPhase! timer:!globalPhaseTimer!"

:: Pac-Man
set /a "r=baseRow+1"
<nul set /p ".=%ESC%[!r!;!col!H%ESC%[K%PACMAN_COLOR%PAC (!PacmanX!,!PacmanY!) dir:!Pacman_direction! node:!pacManNodeID!"

:: Score / pellets
set /a "r=baseRow+2"
<nul set /p ".=%ESC%[!r!;!col!H%ESC%[K%GREEN%Score:!score!  Pellets:!pelletsRemaining!  Eaten:!pelletsEaten!"

:: Blinky
set /a "r=baseRow+3"
set "_bx=!BlinkyX!" & set "_by=!BlinkyY!"
set "_bt=!roadMapData[%_bx%,%_by%]!"
<nul set /p ".=%ESC%[!r!;!col!H%ESC%[K%BLINKY_COLOR%Blinky: !Blinky_mode! (tile:!_bt!) [mode:!Blinky_mode!]"

:: Pinky
set /a "r=baseRow+4"
set "_kx=!PinkyX!" & set "_ky=!PinkyY!"
set "_kt=!roadMapData[%_kx%,%_ky%]!"
<nul set /p ".=%ESC%[!r!;!col!H%ESC%[K%PINKY_COLOR%Pinky:  !Pinky_mode! (tile:!_kt!) [mode:!Pinky_mode!]"

:: Inky
set /a "r=baseRow+5"
set "_ix=!InkyX!" & set "_iy=!InkyY!"
set "_it=!roadMapData[%_ix%,%_iy%]!"
<nul set /p ".=%ESC%[!r!;!col!H%ESC%[K%INKY_COLOR%Inky:   !Inky_mode! (tile:!_it!) [mode:!Inky_mode!]"

:: Clyde
set /a "r=baseRow+6"
set "_cx=!ClydeX!" & set "_cy=!ClydeY!"
set "_ct=!roadMapData[%_cx%,%_cy%]!"
<nul set /p ".=%ESC%[!r!;!col!H%ESC%[K%CLYDE_COLOR%Clyde:  !Clyde_mode! (tile:!_ct!) [mode:!Clyde_mode!]"

:: Inky seek debug
::set /a "r=baseRow+9"
::<nul set /p ".=%ESC%[!r!;!col!H%ESC%[K%INKY_COLOR%Inky pos:(!InkyX!,!InkyY!) home:(!INKYHomeX!,!INKYHomeY!)"


:: Fruit 1
set /a "r=baseRow+7"
set /a "f1dots=fruitAppearDots[1]-pelletsEaten"
if !f1dots! LSS 0 set /a "f1dots=0"
if !fruitSpawned1! EQU 1 set /a "f1dots=0"
set "f1timer=0"
set "f1color=%GRAY%"
if !fruitActive! EQU 1 if !fruitSpawned2! EQU 0 (
    set "f1color=!fruitColor[%currentLevel%]!"
    set "f1timer=!fruitTimer!"
)
<nul set /p ".=%ESC%[!r!;!col!H%ESC%[K!f1color!Fruit1: !fruitName[%currentLevel%]!  until:!f1dots!  timer:!f1timer!%RESET%"

:: Fruit 2
set /a "r=baseRow+8"
set /a "f2dots=fruitAppearDots[2]-pelletsEaten"
if !f2dots! LSS 0 set /a "f2dots=0"
if !fruitSpawned2! EQU 1 set /a "f2dots=0"
set "f2timer=0"
set "f2color=%GRAY%"
if !fruitActive! EQU 1 if !fruitSpawned2! EQU 1 (
    set "f2color=!fruitColor[%currentLevel%]!"
    set "f2timer=!fruitTimer!"
)
<nul set /p ".=%ESC%[!r!;!col!H%ESC%[K!f2color!Fruit2: !fruitName[%currentLevel%]!  until:!f2dots!  timer:!f2timer!%RESET%"

