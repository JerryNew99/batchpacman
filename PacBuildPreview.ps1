<#
 PacBuildPreview.ps1 - animated console replay of NewPacGenQ.bat's map build
 ----------------------------------------------------------------------------
 Replays the generator's pipeline on any maze WITHOUT writing pacMap02.dat:
   1. Visual maze layout (row by row)
   2. AI navigation grid - bitsum tile classification (orange=path corners,
      green=3-way nodes, blue=4-way nodes)
   3. Ghost cage stamp (G=gate node 10, ^=11 forced up, >=12, <=14)
   4. Tunnels (2) and teleports (9)
   5. Pathfinding seeks crawling out of every node, colored by direction
      (U=yellow, L=green, D=red, R=blue) with a connection log

 The tile/node/seek logic is copied from NewPacGenQ.bat v2.3 (bitsumLookup,
 cornerRedirect, U L D R order, 20-step abort, teleport wrap) and produces
 the identical node graph - verify with -DumpGraph against pacMap02.dat.

 USAGE
   .\PacBuildPreview.ps1                       replay the maze inside NewPacGenQ.bat
   .\PacBuildPreview.ps1 -MapFile mapRows.txt  preview an export from PacLevelEditor.html
   .\PacBuildPreview.ps1 -Delay 2              faster animation (ms per draw)
   .\PacBuildPreview.ps1 -Instant              no animation, final picture at once
   .\PacBuildPreview.ps1 -DumpGraph            no drawing - print node graph (for diffing)
#>
param(
    [string]$MapFile,
    [int]$Delay = 8,
    [switch]$Instant,
    [switch]$DumpGraph
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$esc = [char]27

# special map characters built from codepoints so this file stays ASCII-safe
$chPellet = [string][char]0x00B7   # middle dot
$chPower  = [string][char]0x25CB   # white circle
$chGate   = [string][char]0x2500   # box drawings light horizontal
$WALKSET  = "$chPellet$chPower+tTPF"

# ----- load maze rows: mapRow[] block or raw rows -------------------------
if (-not $MapFile) {
    $MapFile = Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) 'NewPacGenQ.bat'
}
$raw = Get-Content -Raw -Encoding UTF8 -LiteralPath $MapFile
$ms = [regex]::Matches($raw, 'set "mapRow\[(\d+)\]=([^"]*)"')
$rows = @()
if ($ms.Count -gt 0) {
    $tmp = @{}
    foreach ($m in $ms) { $tmp[[int]$m.Groups[1].Value] = $m.Groups[2].Value }
    for ($i = 0; $i -lt $tmp.Count; $i++) {
        if (-not $tmp.ContainsKey($i)) { throw "mapRow[$i] is missing in $MapFile" }
        $rows += $tmp[$i]
    }
} else {
    $rows = @(($raw -split "`r?`n") | ForEach-Object { $_.TrimEnd() } | Where-Object { $_.Length -gt 0 })
}
$H = $rows.Count
$W = ($rows | Measure-Object -Property Length -Maximum).Maximum
$rows = @($rows | ForEach-Object { $_.PadRight($W, '-') })

# ----- mazeMap init (ProcessMapData): walkable=1, teleport=9, wall/void=0 --
$map = New-Object 'int[,]' $H, $W
$tunnels = @(); $teleports = @(); $gate = $null
for ($y = 0; $y -lt $H; $y++) {
    for ($x = 0; $x -lt $W; $x++) {
        $c = [string]$rows[$y][$x]
        # -ceq: case matters, T=teleport vs t=tunnel (-eq would merge them)
        if ($c -ceq 'T')           { $map[$y, $x] = 9; $teleports += , @($x, $y) }
        elseif ($c -ceq 't')       { $map[$y, $x] = 1; $tunnels   += , @($x, $y) }
        elseif ($c -eq $chGate)    { $map[$y, $x] = 1; $gate = @($x, $y) }
        elseif ($WALKSET.Contains($c)) { $map[$y, $x] = 1 }
        else                       { $map[$y, $x] = 0 }
    }
}

# ----- lookup tables copied from NewPacGenQ.bat ----------------------------
# bitsum flags: U=1, R=2, D=4, L=8
$BITSUM = @(1, 1, 1, 5, 1, 1, 6, 3, 1, 7, 1, 3, 8, 3, 3, 4)
$REDIR  = @{ '5D'='R'; '5L'='U'; '6U'='R'; '6L'='D'; '7D'='L'; '7R'='U'; '8U'='L'; '8R'='D' }
$DIRS   = 'U', 'L', 'D', 'R'                       # ALL_DIRECTIONS order
$DX = @{U=0; L=-1; D=0; R=1}; $DY = @{U=-1; L=0; D=1; R=0}
$valGlyph = @{10='G'; 11='^'; 12='>'; 14='<'}      # cage tiles, 1 char wide

# ----- colors (generator's palette) ----------------------------------------
$cWall   = "$esc[38;2;33;33;222m";  $cPellet = "$esc[38;2;255;184;174m"
$cGatePk = "$esc[38;2;255;184;255m"; $cDim   = "$esc[38;2;70;70;90m"
$cZero   = "$esc[38;2;26;26;38m";   $cOrange = "$esc[38;2;255;120;0m"
$cGreen  = "$esc[32m"; $cBlue = "$esc[34m"; $cYellow = "$esc[33m"; $cRed = "$esc[31m"
$dirColor = @{U=$cYellow; L=$cGreen; D=$cRed; R=$cBlue}
$cBanner = "$esc[93m"; $cHead = "$esc[96m"; $reset = "$esc[0m"

# ----- screen layout --------------------------------------------------------
$mazeOX = 2; $mazeOY = 4
$navOX  = $mazeOX + $W + 4
$logY   = $mazeOY + $H + 1
if ($Instant) { $Delay = 0 }

function WriteAt([int]$x, [int]$y, [string]$s) { [Console]::Write("$esc[$y;${x}H$s") }
function Banner([string]$msg) { WriteAt 2 2 ("$cBanner$msg$reset$esc[K") }
function Tick { if ($Delay -gt 0) { Start-Sleep -Milliseconds $Delay } }

function NavCell([int]$x, [int]$y, [int]$v, [string]$color) {
    $g = if ($valGlyph.ContainsKey($v)) { $valGlyph[$v] } else { [string]$v }
    WriteAt ($navOX + $x) ($mazeOY + $y) "$color$g$reset"
}

# ============================================================================
#  DUMP MODE - no drawing, print the derived graph and exit
# ============================================================================
$drawing = -not $DumpGraph

if ($drawing) {
    try { if ([Console]::WindowWidth -lt ($navOX + $W + 2)) {
        Write-Warning "Console window narrower than $($navOX+$W+2) columns - panels will wrap. Widen the window for the side-by-side view."
    } } catch {}
    [Console]::Write("$esc[2J$esc[?25l")
    WriteAt 2 1 ("$cHead== Pac-Man build preview - $([IO.Path]::GetFileName($MapFile)) ($W x $H) ==$reset")
    WriteAt $mazeOX  ($mazeOY - 1) ("$cYellow Visual Layout$reset")
    WriteAt $navOX   ($mazeOY - 1) ("$cHead AI Navigation Grid$reset")
}

try {
    # ----- phase 1: visual maze (DisplayMaze) -------------------------------
    if ($drawing) {
        Banner 'Rendering visual maze layout...'
        for ($y = 0; $y -lt $H; $y++) {
            $sb = New-Object System.Text.StringBuilder
            for ($x = 0; $x -lt $W; $x++) {
                $c = [string]$rows[$y][$x]
                if ($c -eq '-')                            { [void]$sb.Append(' ') }
                elseif ($c -eq $chPellet -or $c -eq $chPower) { [void]$sb.Append("$cPellet$c") }
                elseif ($c -eq $chGate)                    { [void]$sb.Append("$cGatePk$c") }
                elseif ($c -eq 'P' -or $c -eq 'F')         { [void]$sb.Append("$cDim+") }   # generator hides spawns
                elseif ($WALKSET.Contains($c))             { [void]$sb.Append("$cDim$c") }
                else                                       { [void]$sb.Append("$cWall$c") }
            }
            WriteAt $mazeOX ($mazeOY + $y) ($sb.ToString() + $reset)
            Tick
        }
        # nav grid baseline of dark zeros
        for ($y = 0; $y -lt $H; $y++) {
            WriteAt $navOX ($mazeOY + $y) ($cZero + ('0' * $W) + $reset)
        }
    }

    # ----- phase 2: classification (NodeInitAndID / GetSurroundingValues) ---
    if ($drawing) { Banner 'Analyzing intersections and creating navigation nodes...' }
    for ($y = 0; $y -lt $H; $y++) { $map[$y, 0] = 0; $map[$y, ($W - 1)] = 0 }
    $nodes = @($null)   # 1-based like the generator
    $coord = @{}
    for ($y = 1; $y -le $H - 2; $y++) {
        for ($x = 1; $x -le $W - 2; $x++) {
            if ($map[$y, $x] -eq 0) { continue }
            $count = 0; $bits = 0
            if ($map[($y - 1), $x] -ne 0) { $count++; $bits += 1 }
            if ($map[$y, ($x - 1)] -ne 0) { $count++; $bits += 8 }
            if ($map[($y + 1), $x] -ne 0) { $count++; $bits += 4 }
            if ($map[$y, ($x + 1)] -ne 0) { $count++; $bits += 2 }
            $v = $BITSUM[$bits]
            $map[$y, $x] = $v
            if ($count -ge 3) {
                $nd = @{Id = $nodes.Count; X = $x; Y = $y; U = -1; L = -1; D = -1; R = -1
                        distU = 999; distL = 999; distD = 999; distR = 999}
                if ($bits -eq 7)  { $nd['L'] = 0 }
                if ($bits -eq 11) { $nd['D'] = 0 }
                if ($bits -eq 13) { $nd['R'] = 0 }
                if ($bits -eq 14) { $nd['U'] = 0 }
                $coord["$x,$y"] = $nd.Id
                $nodes += $nd
            }
            if ($drawing) {
                $color = if ($count -eq 4) { $cBlue } elseif ($count -eq 3) { $cGreen } else { $cOrange }
                NavCell $x $y $v $color
                Tick
            }
        }
    }

    # ----- phase 3: ghost cage stamp (after NodeInitAndID, like generator) --
    if ($gate) {
        if ($drawing) { Banner 'Stamping ghost cage tiles...' }
        $gx = $gate[0]; $gy = $gate[1]
        $stamps = @(
            @($gx, ($gy - 1), 10),
            @($gx, $gy, 11),
            @(($gx - 1), ($gy + 1), 12),
            @($gx, ($gy + 1), 11),
            @(($gx + 1), ($gy + 1), 14)
        )
        foreach ($s in $stamps) {
            $sx = $s[0]; $sy = $s[1]; $sv = $s[2]
            if ($sx -ge 0 -and $sy -ge 0 -and $sx -lt $W -and $sy -lt $H) {
                $map[$sy, $sx] = $sv
                if ($drawing) { NavCell $sx $sy $sv $cGatePk; Tick }
            }
        }
    }

    # ----- phase 4: tunnels and teleports ------------------------------------
    if ($drawing) { Banner 'Processing special features (tunnels/teleports)...' }
    foreach ($t in $tunnels)   { $map[$t[1], $t[0]] = 2; if ($drawing) { NavCell $t[0] $t[1] 2 $cHead; Tick } }
    foreach ($t in $teleports) { $map[$t[1], $t[0]] = 9; if ($drawing) { NavCell $t[0] $t[1] 9 $cGatePk; Tick } }

    # ----- phase 5: pathfinding seeks (StartPathing / :seek) -----------------
    if ($drawing) { Banner 'Building AI pathfinding network...' }
    $connCount = 0
    for ($i = 1; $i -lt $nodes.Count; $i++) {
        $nd = $nodes[$i]
        foreach ($d in $DIRS) {
            if ($nd[$d] -ne -1) { continue }
            $dir = $d; $cx = $nd.X; $cy = $nd.Y; $mc = 0
            while ($mc -le 20) {
                $nx = $cx + $DX[$dir]; $ny = $cy + $DY[$dir]
                $v = 0
                if ($nx -ge 0 -and $ny -ge 0 -and $nx -lt $W -and $ny -lt $H) { $v = $map[$ny, $nx] }
                if ($v -eq 0) { break }
                $cx = $nx; $cy = $ny
                if ($drawing) { NavCell $cx $cy $v $dirColor[$d]; Tick }
                if ($v -eq 3 -or $v -eq 4) {
                    $nd[$d] = $coord["$cx,$cy"]
                    $nd["dist$d"] = $mc
                    $connCount++
                    if ($drawing) {
                        WriteAt 2 $logY ("$cDim seeks:$reset node {0,2} -{1}> node {2,2}  (dist {3,2})   connections: {4}$esc[K" -f $i, $d, $nd[$d], $mc, $connCount)
                    }
                    break
                }
                if ($v -ge 5 -and $v -le 8) {
                    $r = $REDIR["$v$dir"]
                    if ($r) { $dir = $r }
                }
                elseif ($v -eq 9) {
                    if ($dir -eq 'L') { $cx = $W - 1 } elseif ($dir -eq 'R') { $cx = 0 }
                }
                $mc++
            }
        }
    }

    if ($DumpGraph) {
        # machine-readable graph for diffing against pacMap02.dat
        "NODES $($nodes.Count - 1)"
        for ($i = 1; $i -lt $nodes.Count; $i++) { "NODE $($nodes[$i].X),$($nodes[$i].Y),$i" }
        "CONNS $connCount"
        for ($i = 1; $i -lt $nodes.Count; $i++) {
            foreach ($d in $DIRS) { if ($nodes[$i][$d] -gt 0) { "CONN $i,$d,$($nodes[$i][$d])" } }
        }
        if ($gate) { "GATENODE $($coord["$($gate[0]),$($gate[1] - 1)"])" }
    } else {
        Banner ("Done - {0} nodes, {1} connections.  (G=gate node  ^ > < = cage forced tiles)" -f ($nodes.Count - 1), $connCount)
        WriteAt 1 ($logY + 1) $reset
    }
}
finally {
    if ($drawing) { [Console]::Write("$esc[?25h$reset$esc[$($logY + 1);1H") }
}
