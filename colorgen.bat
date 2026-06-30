@echo off
setlocal enabledelayedexpansion
REM ============================================================================
REM  colorgen.bat - Monochromatic (single-wavelength) color ramp generator
REM
REM  Prints a ramp of spectral colors between two wavelengths as 24-bit ANSI
REM  truecolor escape codes, with a visible swatch for each.
REM
REM  Method: real human-eye color science (the "match the cones" approach).
REM    1. CIE 1931 2-deg color-matching functions (the measured L/M/S cone
REM       response) map each wavelength -> XYZ.                  [CMF table below]
REM    2. XYZ -> linear sRGB via the standard D65 matrix (your monitor's actual
REM       red/green/blue primaries).
REM    3. Out-of-gamut clip: spectral colors are more saturated than any screen
REM       can show, so negative channels are clamped to 0.
REM    4. Hue/brightness split: per-color normalize for a vivid hue, then dim by
REM       photopic luminosity V(lambda) (sqrt-compressed, floor 0.30) so the
REM       spectral ends fade like a real rainbow and deep-red steps stay distinct.
REM    5. sRGB gamma encode -> 0..255.
REM  Integer-only (set /a): CMFs are scaled x10000, the sRGB transfer is a LUT.
REM
REM  Usage:  colorgen.bat [start] [end] [steps] [flags...]
REM          colorgen.bat 400 700 16
REM          colorgen.bat violet red 16   (color names -> representative nm)
REM          colorgen.bat 530 400 9 full  (flag "full" = vivid, no dimming)
REM          colorgen.bat 530 400 27 full raw   (flag "raw" = emit "R G B" lines)
REM          colorgen.bat                 (prompts for each value)
REM
REM  Flags (any order, after steps): full  raw  wheel  cw  ccw
REM
REM  WHEEL mode ("wheel" flag): start/end are HUE ANGLES 0-360 deg (or names),
REM  and the ramp travels the full hue circle and WRAPS - so it can go from
REM  purple all the way around to red. Pick direction with cw/ccw:
REM          colorgen.bat purple red 8 wheel cw    (short way, via magenta)
REM          colorgen.bat purple red 8 wheel ccw   (long way, via the spectrum)
REM          colorgen.bat red red 24 wheel cw full (one full rainbow loop)
REM  The 0-270 deg arc is the CMF-accurate spectrum (red->violet); 270-360 deg
REM  is the non-spectral "line of purples" (red+violet) that closes the circle.
REM
REM  start/end accept a wavelength in nm OR a color name (case-insensitive):
REM    red=650  orange=600  yellow=580  green=530  blue=470  indigo=445  violet/purple=410
REM
REM  Visible range is ~380-780 nm; values outside render as black.
REM  For round-number steps: swatches = (range / step) + 1  (e.g. 400-700 @20 = 16)
REM ============================================================================

REM -- Capture the ESC (0x1B) control character ------------------------------
for /F %%a in ('echo prompt $E^| cmd') do set "ESC=%%a"
set "RST=%ESC%[0m"

REM -- CIE 1931 2-deg standard observer CMFs, 380..780 nm @10nm, scaled x10000 --
set "i=0"
for %%v in (14 42 143 435 1344 2839 3483 3362 2908 1954 956 320 49 93 633 1655 2904 4334 5945 7621 9163 10263 10622 10026 8544 6424 4479 2835 1649 874 468 227 114 58 29 14 7 3 2 1 0) do (set "CX_!i!=%%v"& set /a i+=1)
set "i=0"
for %%v in (0 1 4 12 40 116 230 380 600 910 1390 2080 3230 5030 7100 8620 9540 9950 9950 9520 8700 7570 6310 5030 3810 2650 1750 1070 610 320 170 82 41 21 10 5 2 1 1 0 0) do (set "CY_!i!=%%v"& set /a i+=1)
set "i=0"
for %%v in (65 201 679 2074 6456 13856 17471 17721 16692 12876 8130 4652 2720 1582 782 422 203 87 39 21 17 11 8 3 2 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0) do (set "CZ_!i!=%%v"& set /a i+=1)

REM -- sRGB gamma-encode LUT: linear per-mille -> encoded per-mille @ 50 steps --
set "i=0"
for %%v in (0 248 349 424 484 537 584 626 665 701 735 768 798 827 854 881 906 931 955 978 1000) do (set "S_!i!=%%v"& set /a i+=1)

REM -- Hue-wheel wavelength anchors (nm) at angles 0,30,...,270 deg ----------
REM    0=red ... 270=violet; 270..360 deg is the non-spectral line of purples.
set "i=0"
for %%v in (680 605 580 555 530 505 490 475 460 410) do (set "WL_!i!=%%v"& set /a i+=1)
REM -- Purple-arc endpoints: CMF XYZ of violet(410nm) and red(680nm), once ----
set "Wt=4100"
call :cmf_lookup
set "VX=!Xi!" & set "VY=!Yi!" & set "VZ=!Zi!"
set "Wt=6800"
call :cmf_lookup
set "RX=!Xi!" & set "RY=!Yi!" & set "RZ=!Zi!"

REM -- Arguments / prompts ---------------------------------------------------
set "wlStart=%~1"
set "wlEnd=%~2"
set "steps=%~3"
for %%F in (%4 %5 %6 %7) do (
    if /I "%%F"=="full"  set "FULLBRIGHT=1"
    if /I "%%F"=="raw"   set "RAW=1"
    if /I "%%F"=="wheel" set "WHEEL=1"
    if /I "%%F"=="cw"    set "DIR=cw"
    if /I "%%F"=="ccw"   set "DIR=ccw"
)
set "manual="
if "%wlStart%"=="" ( set /p "wlStart=Start wavelength (nm or color name): " & set "manual=1" )
if "%wlEnd%"==""   ( set /p "wlEnd=End wavelength   (nm or color name): " & set "manual=1" )
if "%steps%"==""   ( set /p "steps=Number of steps: " & set "manual=1" )

set /a "steps=steps" 2>nul
if %steps% LSS 1 set "steps=1"
set /a "den=steps-1"
set /a "last=steps-1"

if defined WHEEL (
    REM -- Wheel mode: resolve to hue angles (0..360) and pick wrap direction --
    call :name2angle wlStart
    call :name2angle wlEnd
    set /a "aStart=wlStart" 2>nul
    set /a "aEnd=wlEnd" 2>nul
    set /a "aStart=((aStart%%360)+360)%%360"
    set /a "aEnd=((aEnd%%360)+360)%%360"
    set /a "aDelta=aEnd-aStart"
    if /I "!DIR!"=="cw"  if !aDelta! LEQ 0 set /a "aDelta+=360"
    if /I "!DIR!"=="ccw" if !aDelta! GEQ 0 set /a "aDelta-=360"
    if not defined DIR (
        if !aDelta! GTR 180  set /a "aDelta-=360"
        if !aDelta! LSS -180 set /a "aDelta+=360"
    )
    set "HDR=Hue wheel  !aStart!deg -> !aEnd!deg  (!steps! steps)"
) else (
    REM -- Spectral mode: resolve color names to representative nm -------------
    call :name2nm wlStart
    call :name2nm wlEnd
    set /a "wlStart=wlStart" 2>nul
    set /a "wlEnd=wlEnd" 2>nul
    set /a "wlStart_t=wlStart*10"
    set /a "wlEnd_t=wlEnd*10"
    set "HDR=Monochromatic ramp  !wlStart! nm -> !wlEnd! nm  (!steps! steps)"
)

set "BAR="
if not defined RAW (
    echo.
    echo   !HDR!
    echo   ------------------------------------------------------------
)
for /L %%i in (0,1,!last!) do call :emitStep %%i
if not defined RAW (
    echo   ------------------------------------------------------------
    echo.
    echo   Gradient bar:
    <nul set /p "=  %BAR%%RST%"
    echo.
    echo.
    if defined manual (
        <nul set /p "=  Press any key to exit . . ."
        pause >nul
        echo.
    )
)
endlocal
goto :eof

REM ==========================================================================
:emitStep
set "i=%1"
if defined WHEEL (
    REM -- Interpolate hue angle around the wheel (with wrap) ----------------
    if %den% LEQ 0 (
        set /a "wang=aStart"
    ) else (
        set /a "wnum=aDelta*i"
        if !wnum! GEQ 0 ( set /a "wang=aStart+(wnum+den/2)/den" ) else ( set /a "wang=aStart+(wnum-den/2)/den" )
    )
    set /a "wang=((wang%%360)+360)%%360"
    call :wheel2rgb !wang!
    set "LABEL=!wang!deg "
) else (
    REM -- Interpolate wavelength (carried in tenths of a nm for precision) --
    if %den% LEQ 0 (
        set /a "Wt=wlStart_t"
    ) else (
        set /a "num=(wlEnd_t-wlStart_t)*i"
        if !num! GEQ 0 ( set /a "Wt=wlStart_t+(num+den/2)/den" ) else ( set /a "Wt=wlStart_t+(num-den/2)/den" )
    )
    call :wl2rgb
    set /a "wlInt=Wt/10"
    set /a "wlDec=Wt%%10"
    if !wlDec! LSS 0 set /a "wlDec=-wlDec"
    if !wlInt! LSS 0 set /a "wlInt=-wlInt"
    set "LABEL=!wlInt!.!wlDec! nm"
)

REM -- Raw mode: emit "R G B" only (for programmatic capture, e.g. PacBatch) --
if defined RAW ( echo !r! !g! !b! & goto :eof )

set "SW=!ESC![48;2;!r!;!g!;!b!m        !RST!"
set "BAR=!BAR!!ESC![48;2;!r!;!g!;!b!m  "

set "rp=  !r!" & set "rp=!rp:~-3!"
set "gp=  !g!" & set "gp=!gp:~-3!"
set "bp=  !b!" & set "bp=!bp:~-3!"

<nul set /p "=  !SW!  "
echo !LABEL!   rgb(!rp!,!gp!,!bp!)   48;2;!r!;!g!;!b!
goto :eof

REM ==========================================================================
:wl2rgb
REM  Sets r,g,b (0..255) from Wt (tenths of nm) via the CMF -> sRGB pipeline.
if %Wt% LSS 3800 ( set "r=0" & set "g=0" & set "b=0" & goto :eof )
if %Wt% GTR 7800 ( set "r=0" & set "g=0" & set "b=0" & goto :eof )
call :cmf_lookup
call :xyz2rgb
goto :eof

REM ==========================================================================
:cmf_lookup
REM  Interpolate the cone-response CMFs at Wt (tenths of nm) -> Xi,Yi,Zi (x10000).
set /a "rel=Wt-3800"
set /a "idx=rel/100"
set /a "frac=rel-idx*100"
if %idx% GEQ 40 ( set "idx=40" & set "frac=0" )
set /a "idx2=idx+1"
if %idx2% GTR 40 set "idx2=40"
set /a "Xi=CX_%idx%+(CX_%idx2%-CX_%idx%)*frac/100"
set /a "Yi=CY_%idx%+(CY_%idx2%-CY_%idx%)*frac/100"
set /a "Zi=CZ_%idx%+(CZ_%idx2%-CZ_%idx%)*frac/100"
goto :eof

REM ==========================================================================
:xyz2rgb
REM  Xi,Yi,Zi (x10000) -> r,g,b (0..255): D65 matrix, gamut clip, vivid
REM  per-color normalize, brightness (V(lambda) unless FULLBRIGHT), sRGB gamma.
REM -- XYZ -> linear sRGB (D65 matrix, coeffs x10000) -----------------------
set /a "Rc=32406*Xi-15372*Yi-4986*Zi"
set /a "Gc=-9689*Xi+18758*Yi+415*Zi"
set /a "Bc=557*Xi-2040*Yi+10570*Zi"

REM -- Clip out-of-gamut (negative) channels to 0 ---------------------------
set /a "Rc=Rc&~(Rc>>31)"
set /a "Gc=Gc&~(Gc>>31)"
set /a "Bc=Bc&~(Bc>>31)"

REM -- Per-color normalize to max channel = 1000 (vivid hue) -----------------
set /a "mx=Rc"
set /a "t=Gc-mx, mx=mx+(t&~(t>>31))"
set /a "t=Bc-mx, mx=mx+(t&~(t>>31))"
if %mx% LSS 1 ( set "r=0" & set "g=0" & set "b=0" & goto :eof )
set /a "mxk=mx/1000"
if %mxk% LSS 1 set "mxk=1"
set /a "nr=Rc/mxk"
set /a "ng=Gc/mxk"
set /a "nb=Bc/mxk"

REM -- Brightness: full mode = vivid (Bfac=1000); else dim by luminosity V(lambda)
set "Bfac=1000"
if not defined FULLBRIGHT (
    set /a "ybn=Yi*1000/9950"
    if !ybn! LSS 0 set "ybn=0"
    set /a "isqin=ybn*1000"
    call :isqrt !isqin!
    set /a "Bfac=300+700*isq/1000"
    if !Bfac! GTR 1000 set "Bfac=1000"
)
set /a "lr=nr*Bfac/1000"
set /a "lg=ng*Bfac/1000"
set /a "lb=nb*Bfac/1000"

REM -- sRGB gamma encode and scale to 0..255 --------------------------------
call :srgb %lr%
set "er=!sOut!"
call :srgb %lg%
set "eg=!sOut!"
call :srgb %lb%
set "eb=!sOut!"
set /a "r=(er*255+500)/1000"
set /a "g=(eg*255+500)/1000"
set /a "b=(eb*255+500)/1000"
if %r% GTR 255 set "r=255"
if %g% GTR 255 set "g=255"
if %b% GTR 255 set "b=255"
goto :eof

REM ==========================================================================
:srgb
REM  sOut = sRGB-encoded per-mille for linear per-mille %1, via LUT interp.
set /a "v=%1"
if %v% LSS 0 set "v=0"
if %v% GTR 1000 set "v=1000"
set /a "si=v/50"
if %si% GEQ 20 ( set "sOut=1000" & goto :eof )
set /a "si2=si+1"
set /a "sf=v-si*50"
set /a "lo=S_%si%"
set /a "hi=S_%si2%"
set /a "sOut=lo+(hi-lo)*sf/50"
goto :eof

REM ==========================================================================
:isqrt
REM  isq = floor(sqrt(%1)) via integer Newton's method.
set /a "n=%1"
if %n% LSS 2 ( set "isq=%n%" & goto :eof )
set /a "x=n"
set /a "y=(x+1)/2"
:isqloop
if %y% LSS %x% (
    set /a "x=y"
    set /a "y=(x+n/x)/2"
    goto :isqloop
)
set "isq=%x%"
goto :eof

REM ==========================================================================
:name2nm
REM  If the variable named %1 holds a color name, replace it with a
REM  representative spectral wavelength (nm). Numeric input is left untouched.
call set "v=%%%1%%"
set "nm="
if /I "%v%"=="red"    set "nm=650"
if /I "%v%"=="orange" set "nm=600"
if /I "%v%"=="yellow" set "nm=580"
if /I "%v%"=="green"  set "nm=530"
if /I "%v%"=="blue"   set "nm=470"
if /I "%v%"=="indigo" set "nm=445"
if /I "%v%"=="violet" set "nm=410"
if /I "%v%"=="purple" set "nm=410"
if defined nm set "%1=%nm%"
goto :eof

REM ==========================================================================
:name2angle
REM  If the variable named %1 holds a color name, replace it with a hue-wheel
REM  angle (0..360 deg). Numeric input (an angle) is left untouched.
call set "v=%%%1%%"
set "na="
if /I "%v%"=="red"     set "na=0"
if /I "%v%"=="orange"  set "na=30"
if /I "%v%"=="yellow"  set "na=60"
if /I "%v%"=="green"   set "na=120"
if /I "%v%"=="cyan"    set "na=180"
if /I "%v%"=="blue"    set "na=240"
if /I "%v%"=="indigo"  set "na=255"
if /I "%v%"=="violet"  set "na=270"
if /I "%v%"=="purple"  set "na=300"
if /I "%v%"=="magenta" set "na=315"
if /I "%v%"=="pink"    set "na=330"
if defined na set "%1=%na%"
goto :eof

REM ==========================================================================
:wheel2rgb
REM  Sets r,g,b (0..255) for hue-wheel angle %1 (0..360 deg). The 0..270 arc is
REM  the CMF spectrum (red->violet); 270..360 is the non-spectral line of
REM  purples (violet->red mix) that closes the circle.
set /a "ang=%1"
set /a "ang=((ang%%360)+360)%%360"
if %ang% LEQ 270 (
    set /a "wseg=ang/30"
    set /a "wfrac=ang-wseg*30"
    set /a "wseg2=wseg+1"
    if !wseg2! GTR 9 set "wseg2=9"
    set /a "wl=WL_!wseg!+(WL_!wseg2!-WL_!wseg!)*wfrac/30"
    set /a "Wt=wl*10"
    call :cmf_lookup
    call :xyz2rgb
) else (
    set /a "ps=(ang-270)*1000/90"
    set /a "Xi=VX+(RX-VX)*ps/1000"
    set /a "Yi=VY+(RY-VY)*ps/1000"
    set /a "Zi=VZ+(RZ-VZ)*ps/1000"
    call :xyz2rgb
)
goto :eof
