# Startet die Testgruppen parallel. Jede Gruppe ist ein eigener Prozess mit Zeitlimit.
#   powershell -ExecutionPolicy Bypass -File tests\run.ps1            alle Tests
#   powershell -ExecutionPolicy Bypass -File tests\run.ps1 route fps  nur diese Gruppen
param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Groups)

$quiet = $Groups.Count -eq 1 -and $Groups[0] -eq "ohne-tempo"; if ($quiet) { $Groups = @() }; $still = $Groups.Count -eq 1 -and $Groups[0] -eq "pudding-ohne-tempo"; if ($still) { $Groups = @("pudding") }
$root = Split-Path $PSScriptRoot
$godot = Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine*\*_console.exe" | Select-Object -Last 1
$logs = Join-Path $root 'build\testlogs'
New-Item -ItemType Directory -Force $logs | Out-Null
$logic = 'bewegung', 'wellensprung', 'mensch-1', 'mensch-2', 'mensch-3', 'mensch-4', 'route', 'gegner', 'fehler', 'zufall-1', 'zufall-2', 'zufall-3', 'kamera', 'anzeige', 'level1', 'level2', 'level3', 'boss', 'arten', 'bausteine', 'spielstand', 'musik', 'menues', 'ausgabe', 'verstecke-1', 'verstecke-2', 'verstecke-3'
$rooms = 'raum_kugel-fahrt', 'raum_kugel-kugel', 'raum_glocke-tauchen', 'raum_lasso-schwung', 'raum_lasso-wirbeln', 'raum_lasso-klettern', 'raum_wind-fliegen', 'raum_wind-boe', 'raum_lampe-mine', 'raum_sahne-sahne', 'raum_sahne-bauen', 'raum_arena-regeln', 'raum_arena-stur-0-0', 'raum_arena-stur-1-0', 'raum_arena-stur-2-0', 'raum_arena-klug-0-0', 'raum_arena-klug-1-0', 'raum_arena-klug-2-0', 'raum_arena-klug-2-1', 'raum_becken-oben', 'raum_becken-riff', 'raum_becken-haus', 'raum_becken-keller', 'raum_becken-krawall', 'raum_becken-wal', 'raum_becken-blubber-0-0', 'raum_becken-blubber-1-0', 'raum_becken-blubber-2-1', 'raum_becken-dumm-1-0', 'raum_becken-ahnungslos-0', 'raum_becken-ahnungslos-1', 'raum_becken-ahnungslos-2', 'raum_kipp-kippen', 'raum_kipp-fenster', 'raum_kipp-weg', 'raum_kipp-chaos-3', 'raum_kipp-chaos-4', 'raum_kipp-chaos-7', 'raum_hafen-enten', 'raum_hafen-elfer-1', 'raum_hafen-elfer-2', 'raum_hafen-wrack', 'raum_hafen-brief', 'raum_hafen-piraten', 'raum_hafen-finale', 'raum_hafen-ganz', 'raum_hafen-neustart', 'raum_hafen-tor', 'raum_hafen-wild-0', 'raum_hafen-wild-1', 'raum_hafen-wild-2', 'raum_hafen-wild-3'
# Puddingbecken: ganze Durchlaeufe (b00), Abschnitte (b01 bis b10), Bausteine (b90 bis b96). Nur diese: run.ps1 pudding
$pudding = @(foreach ($g in 0, 1, 2) { foreach ($t in 'oben', 'stadt', 'kuchen', 'wal', 'ziel') { "b00-$t-$g" }; foreach ($n in '01', '03', '04', '07', '08', '09') { "b$n-weg-$g" }; "b05-teil-4-$g"; "b06-klug-$g"; "b10-klug-$g" }) +
    @('b01-kegel', 'b01-loeffel', 'b01-wild-1', 'b02-weg-1', 'b02-hoehle', 'b02-strom', 'b02-wild-1', 'b03-fenster', 'b03-nest', 'b03-krabbe', 'b03-wild-1', 'b04-blind-1', 'b04-stur', 'b04-rast', 'b05-teil-0-1', 'b05-teil-1-1', 'b05-teil-2-1', 'b05-versteck', 'b05-decke-0', 'b05-decke-1', 'b05-decke-2', 'b05-zurueck-0', 'b05-zurueck-1', 'b05-zurueck-2', 'b04-menue-1', 'b07-fahrtmenue-1', 'b08-fahrtmenue-1', 'b10-strudelmenue', 'b05-klavier', 'b05-stur', 'b05-wild-1', 'b06-stur-1', 'b06-wild-1', 'b07-stur', 'b07-wild-1', 'b08-blind', 'b08-wild-1', 'b09-versteck', 'b09-frueh', 'b09-wild-1', 'b10-stur-1', 'b10-strudel', 'b10-insel', 'b10-wild-1', 'b10-wild-2', 'b05-vorbei-1', 'b05-vorbei-2', 'b87-kampf-0', 'b87-kampf-1', 'b87-kampf-2', 'b87-orte', 'b87-lehre', 'b88-werte') +
    @(foreach ($n in 1, 2) { "b01-ahnungslos-$n"; "b02-ahnungslos-$n"; foreach ($r in 1..5) { "b03-ahnungslos-$n-$r" }; foreach ($r in 0, 1, 2, 4) { "b05-ahnungslos-$n-$r" }; foreach ($r in 0..4) { "b07-ahnungslos-$n-$r" } })
$ptempo = @(foreach ($n in 1..7) { 'b{0:00}-tempo' -f $n }) + @('b04-lauf-1', 'b08-lauf-1', 'b09-lauf-1', 'b10-lauf-1')
if ($Groups.Count -eq 1 -and $Groups[0] -eq 'pudding') { $Groups = @('lint') + $pudding + $ptempo }
$visual = 'formel', 'bilder-1', 'bilder-2', 'ansicht-1-0', 'ansicht-1-1', 'ansicht-2-0', 'ansicht-2-1', 'ansicht-3-0', 'ansicht-3-1', 'ansicht-4', 'ansicht-5', 'ansicht-6', 'ansicht-7', 'spielplatz-views', 'raum_kugel-views', 'raum_glocke-views', 'raum_lasso-views', 'raum_wind-views', 'raum_lampe-views', 'raum_sahne-views', 'raum_arena-views', 'raum_becken-views', 'raum_kipp-views', 'raum_hafen-views', 'raum_hafen-zustand-bild', 'raum_kipp-wogenformel'   # brauchen ein Fenster
if (-not $Groups) { $Groups = @('lint', 'klang') + $logic + $rooms + $pudding + $visual + @('fps', 'tempo-1', 'tempo-2', 'tempo-3', 'tempo-4', 'tempo-5', 'raum_kugel-tempo', 'raum_glocke-tempo', 'raum_lasso-tempo', 'raum_wind-tempo', 'raum_lampe-tempo', 'raum_sahne-tempo', 'raum_arena-tempo', 'raum_becken-tempo', 'raum_kipp-tempo', 'raum_hafen-tempo') + $ptempo }

# ohne-tempo: alles ausser den Bildraten, die brauchen den Rechner fuer sich
if ($quiet -or $still) { $Groups = @($Groups | Where-Object { $_ -ne "fps" -and $_ -notlike "tempo-*" -and $_ -notlike "*-tempo" -and $_ -notlike "*-lauf-*" }) }

function Test-Window($n) { ($visual -contains $n) -or ($n -like '*-views') -or ($n -like '*-bild') }

function Start-Group($name) {
    $a = @('--path', "`"$root`"", '--log-file', "`"$logs\$name.godot.log`"")
    if ($name -in 'lint', 'klang') { $a += '--headless', '--script', "tests/$name.gd" }
    elseif ($name -eq 'fps' -or $name -like 'tempo-*' -or $name -like 'profil-*' -or $name -like '*-tempo' -or $name -like '*-lauf-*') { $a += '--disable-vsync', '--resolution', '1x1', '--position', '4000,4000', '--audio-driver', 'Dummy', '--', '--fenster=1920x1080', '--test', "--group=$name" }
    elseif ($name -like 'ansicht-*' -or $name -like '*-views' -or $name -like '*-bild') { $a += '--disable-vsync', '--fixed-fps', '30', '--resolution', '1x1', '--position', '4000,4000', '--audio-driver', 'Dummy', '--', '--fenster=1280x720', '--test', "--group=$name" }
    elseif ($visual -contains $name) { $a += '--disable-vsync', '--fixed-fps', '60', '--resolution', '1x1', '--position', '4000,4000', '--audio-driver', 'Dummy', '--', '--fenster=1600x900', '--test', "--group=$name" }
    else { $a += '--headless', '--fixed-fps', $(if ($name -eq 'anzeige') { '100' } else { '120' }), '--', '--test', "--group=$name", "--limit=$($(if ($name -like 'b00-*') { 230 } else { 110 }))" }
    $p = Start-Process $godot.FullName $a -PassThru -NoNewWindow -RedirectStandardOutput "$logs\$name.txt" -RedirectStandardError "$logs\$name.err.txt"
    $null = $p.Handle
    [pscustomobject]@{ Name = $name; Process = $p }
}

function Show-Group($j, $aborted) {
    $j.Process.WaitForExit() # erst danach stimmt die Endzeit
    if ($aborted) { Write-Output "== $($j.Name): ABGEBROCHEN (Zeitlimit)" }
    elseif ($j.Process.ExitCode -ne 0) { Write-Output "== $($j.Name): FEHLER ($($j.Process.ExitCode))" }
    else { Write-Output ("== {0}: ok ({1:n0} s)" -f $j.Name, ($j.Process.ExitTime - $j.Process.StartTime).TotalSeconds) }
    Get-Content "$logs\$($j.Name).txt", "$logs\$($j.Name).err.txt" -Encoding utf8 | Where-Object { $_ -match '\[ok\]|\[FAIL\]|ERROR|WARNING|LINT|SCRIPT|   at: |gdshader|sung ' }
}

# Startet die Gruppen, sobald ein Platz frei ist: hoechstens $slots zugleich, davon $windows mit Fenster.
function Invoke-Groups($names, $slots, $windows) {
    $waiting = [Collections.ArrayList]@($names)
    $running = @()
    while ($waiting.Count -or $running.Count) {
        foreach ($name in @($waiting)) {
            $open = @($running | Where-Object { Test-Window $_.Name }).Count
            if ($running.Count -ge $slots) { break }
            if ((Test-Window $name) -and $open -ge $windows) { continue }
            $waiting.Remove($name)
            $running += Start-Group $name
        }
        Start-Sleep -Milliseconds 100
        foreach ($j in @($running)) {
            $late = ((Get-Date) - $j.Process.StartTime).TotalSeconds -gt $(if ($j.Name -like 'b00-*') { 245 } else { 120 })
            if (-not $j.Process.HasExited -and -not $late) { continue }
            $aborted = -not $j.Process.HasExited
            if ($aborted) { & taskkill /T /F /PID $j.Process.Id | Out-Null }
            if ($aborted -or $j.Process.ExitCode -ne 0) { $script:failed++ }
            $running = @($running | Where-Object { $_ -ne $j })
            Show-Group $j $aborted
        }
    }
}

$failed = 0
# Bildraten einzeln messen, sonst stoeren die anderen Prozesse die Messung.
$timed = @($Groups | Where-Object { $_ -eq "fps" -or $_ -like "tempo-*" -or $_ -like "profil-*" -or $_ -like "*-tempo" -or $_ -like "*-lauf-*" })
$parallel = @($Groups | Where-Object { $timed -notcontains $_ })
if ($parallel) { Invoke-Groups $parallel ([Math]::Max(4, [Environment]::ProcessorCount - 4)) 4 }
if ($timed) { Invoke-Groups $timed 1 1 }
Write-Output $(if ($failed) { "ERGEBNIS: $failed Gruppe(n) fehlgeschlagen" } else { 'ERGEBNIS: alles ok' })
exit $failed
