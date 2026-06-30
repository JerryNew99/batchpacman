@echo off
setlocal enabledelayedexpansion
:: ===========================================================================
::  hscore.bat  -  submit a score, then show the high-score list
:: ---------------------------------------------------------------------------
::  Usage:  hscore [<score> | reset] [play]
::    - If <score> makes the top 10, the player is prompted for initials and the
::      score is sorted into its place.
::    - If it doesn't, nothing is added.
::    - With no argument, just lists the current top 10 (not an error).
::    - With "reset", clears the board to ten empty slots (score 0, initials "...").
::    - In every case the top 10 is listed, then it waits for a key press.
::    - With "play" as the 2nd arg (game use), the wait becomes a replay prompt and
::      the choice is returned via exit code: 10 = play again, 0 = quit.
::
::  The score file (highscores.txt) lives NEXT TO this .bat (via %~dp0), so it
::  works no matter what directory the calling program runs from. Read it back
::  directly (e.g. Pac-Man parses highscores.txt) — that's not this script's job.
:: ===========================================================================

set "scorefile=%~dp0highscores.txt"
set "PADW=8"                     & rem max 99,999,999 - plenty for Pac-Man
if not exist "%scorefile%" call :initfile

:: ANSI colour setup (same escape trick + ghost palette the game uses)
for /F %%a in ('echo prompt $E ^| cmd') do set "ESC=%%a"
set "RESET=%ESC%[0m"

:: These come from the game (PacConfig.bat) when launched in-game; supply the same
:: literals here so a standalone run (e.g. listing scores directly) stays colored.
if not defined PEACH_WHITE  set "PEACH_WHITE=%ESC%[38;2;255;184;174m"
if not defined BLINKY_COLOR set "BLINKY_COLOR=%ESC%[38;2;255;0;0m"
if not defined PINKY_COLOR  set "PINKY_COLOR=%ESC%[38;2;255;184;255m"
if not defined INKY_COLOR   set "INKY_COLOR=%ESC%[38;2;0;255;255m"
if not defined CLYDE_COLOR  set "CLYDE_COLOR=%ESC%[38;2;255;184;82m"

set "ROWCLR[0]=%BLINKY_COLOR%"
set "ROWCLR[1]=%PINKY_COLOR%"
set "ROWCLR[2]=%INKY_COLOR%"
set "ROWCLR[3]=%CLYDE_COLOR%"

set "v=%~1"
set "mode=%~2"
if /i "%v%"=="reset" (
    call :initfile
    goto :showlist_and_wait
)
if not defined v goto :showlist_and_wait

:: Does this score crack the top 10?
call :rankof
if !rank! gtr 10 goto :showlist_and_wait

:: Qualifies — prompt for initials and sort it into place.
echo NEW HIGH SCORE - rank !rank! of 10
set "ini="
set /p "ini=Enter your initials (3 letters): "
if not defined ini set "ini=AAA"
call :normini
echo %v%,!ini!>> "%scorefile%"
call :sortandsave

:showlist_and_wait
echo.
call :showlist
echo.
:: Standalone (no "play" flag): just wait so the board stays readable, then exit.
if /i not "%mode%"=="play" (
    pause
    exit /b 0
)
:: Game use ("play"): replay prompt (single keypress, no Enter). Return code 10 = replay,
:: 0 = quit. Y is the LAST key in /c so it carries the highest errorlevel (2); replay fires
:: only on that unambiguous Y, and EVERYTHING else (N, Ctrl-C/0, any odd read) falls through
:: to quit — i.e. quit is the safe default, never replay.
choice /c NY /n /m "Play again? (Y)es or (N)o to quit "
if errorlevel 2 exit /b 10
exit /b 0

:: ==========================================================================
::  HELPERS
:: ==========================================================================

:showlist
echo(
echo           %PEACH_WHITE%HIGH  SCORES%RESET%
echo(
set "rank=0"
for /f "tokens=1,2 delims=," %%a in (%scorefile%) do (
    set /a rank+=1
    call :printrow !rank! %%a %%b
)
exit /b 0

:printrow
:: %1=rank  %2=score  %3=initials  -> one colour-cycled, zero-padded row (MAME style).
:: %ci% percent-expands first so !ROWCLR[%ci%]! resolves (no nested delayed expansion).
set /a "ci=(%1-1) %% 4"
set "rk=  %1"
set "sc=00000%2"
echo    !ROWCLR[%ci%]! !rk:~-2!    %3     !sc:~-6!!RESET!
echo(
exit /b 0

:rankof
:: in:  !v! = score to test    out: !rank! = 1-based rank it WOULD take
:: rank = (count of stored scores strictly greater) + 1
set /a better=0
for /f "tokens=1 delims=," %%a in (%scorefile%) do (
    if %%a gtr !v! set /a better+=1
)
set /a rank=better+1
exit /b 0

:normini
:: in/out: !ini!  -> UPPERCASED, spaces stripped, exactly 3 chars (padded/truncated).
:: Defaults to AAA if empty. Pure-batch uppercase via per-letter substring replace.
set "ini=!ini: =!"
if not defined ini set "ini=AAA"
for %%G in ("a=A" "b=B" "c=C" "d=D" "e=E" "f=F" "g=G" "h=H" "i=I" "j=J" "k=K" "l=L" "m=M" "n=N" "o=O" "p=P" "q=Q" "r=R" "s=S" "t=T" "u=U" "v=V" "w=W" "x=X" "y=Y" "z=Z") do set "ini=!ini:%%~G!"
set "tmp=!ini!   "
set "ini=!tmp:~0,3!"
exit /b 0

:sortandsave
:: pad scores to fixed width so SORT does a correct *numeric* descending sort,
:: keep top 10, then strip the padding back off.
:: A per-line sequence (newest line = highest seq) is appended as a secondary
:: key so that when a new score TIES an existing one, the new entry — appended
:: last, so highest seq — sorts ahead of the older equal score.
set "seq=0"
> "%scorefile%.pad" (
    for /f "tokens=1,2 delims=," %%a in (%scorefile%) do (
        set /a seq+=1
        set "s=0000000000%%a"
        set "q=00!seq!"
        echo !s:~-%PADW%!,!q:~-3!,%%b
    )
)
sort /r "%scorefile%.pad" /o "%scorefile%.pad2"
set "count=0"
> "%scorefile%" (
    for /f "tokens=1,3 delims=," %%a in (%scorefile%.pad2) do (
        if !count! lss 10 (
            rem un-pad: prefix 1 to dodge octal, then subtract it back off
            set /a n=1%%a-100000000
            echo !n!,%%b
            set /a count+=1
        )
    )
)
del "%scorefile%.pad" "%scorefile%.pad2" 2>nul
exit /b 0

:initfile
:: (re)create an empty board: ten slots of score 0 with "..." initials.
> "%scorefile%" (
    for /l %%i in (1,1,10) do echo 0,...
)
exit /b 0
