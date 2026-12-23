# Startet alle Testgruppen parallel. Jede Gruppe ist ein eigener Prozess mit Zeitlimit.
#   powershell -ExecutionPolicy Bypass -File tests\run.ps1            alle Tests
#   powershell -ExecutionPolicy Bypass -File tests\run.ps1 route fps  nur diese Gruppen
param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Groups)

$root = Split-Path $PSScriptRoot
$godot = Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine*\*_console.exe" | Select-Object -Last 1
$logs = Join-Path $root 'build\testlogs'
New-Item -ItemType Directory -Force $logs | Out-Null
$logic = 'bewegung', 'wellensprung', 'mensch-1', 'mensch-2', 'mensch-3', 'mensch-4', 'route', 'gegner', 'fehler', 'zufall-1', 'zufall-2', 'zufall-3', 'kamera', 'anzeige', 'level1', 'level2', 'level3', 'boss', 'arten', 'bausteine', 'spielstand', 'menues', 'verstecke-1', 'verstecke-2', 'verstecke-3'
$visual = 'formel', 'bilder-1', 'bilder-2', 'ansicht-1-0', 'ansicht-1-1', 'ansicht-2-0', 'ansicht-2-1', 'ansicht-3-0', 'ansicht-3-1', 'ansicht-4', 'ansicht-5', 'ansicht-6', 'ansicht-7'   # brauchen ein Fenster
if (-not $Groups) { $Groups = @('lint', 'klang') + $logic + $visual + @('fps', 'tempo-1', 'tempo-2', 'tempo-3', 'tempo-4', 'tempo-5') }

function Start-Group($name) {
    $a = @('--path', "`"$root`"", '--log-file', "`"$logs\$name.godot.log`"")
    if ($name -in 'lint', 'klang') { $a += '--headless', '--script', "tests/$name.gd" }
    elseif ($name -eq 'fps' -or $name -like 'tempo-*' -or $name -like 'profil-*') { $a += '--disable-vsync', '--resolution', '1920x1080', '--position', '0,0', '--audio-driver', 'Dummy', '--', '--test', "--group=$name" }
    elseif ($name -like 'ansicht-*') { $a += '--fixed-fps', '30', '--resolution', '1280x720', '--position', '4000,4000', '--audio-driver', 'Dummy', '--', '--test', "--group=$name" }
    elseif ($visual -contains $name) { $a += '--fixed-fps', '60', '--resolution', '1600x900', '--position', '4000,4000', '--audio-driver', 'Dummy', '--', '--test', "--group=$name" }
    else { $a += '--headless', '--fixed-fps', $(if ($name -eq 'anzeige') { '100' } else { '120' }), '--', '--test', "--group=$name" }
    $p = Start-Process $godot.FullName $a -PassThru -NoNewWindow -RedirectStandardOutput "$logs\$name.txt" -RedirectStandardError "$logs\$name.err.txt"
    $null = $p.Handle
    [pscustomobject]@{ Name = $name; Process = $p }
}

function Wait-Groups($jobs) {
    $until = (Get-Date).AddSeconds(95)
    foreach ($j in $jobs) {
        $left = [int][Math]::Max(1, ($until - (Get-Date)).TotalMilliseconds)
        if (-not $j.Process.WaitForExit($left)) {
            & taskkill /T /F /PID $j.Process.Id | Out-Null
            Write-Output "== $($j.Name): ABGEBROCHEN (Zeitlimit)"; $script:failed++
        } elseif ($j.Process.ExitCode -ne 0) { Write-Output "== $($j.Name): FEHLER ($($j.Process.ExitCode))"; $script:failed++ }
        else { Write-Output ("== {0}: ok ({1:n0} s)" -f $j.Name, ($j.Process.ExitTime - $j.Process.StartTime).TotalSeconds) }
        Get-Content "$logs\$($j.Name).txt", "$logs\$($j.Name).err.txt" -Encoding utf8 | Where-Object { $_ -match '\[ok\]|\[FAIL\]|ERROR|WARNING|LINT|SCRIPT|   at: |gdshader|sung ' }
    }
}

$failed = 0
# Bildraten einzeln messen, sonst stoeren die anderen Prozesse die Messung.
$timed = @($Groups | Where-Object { $_ -eq "fps" -or $_ -like "tempo-*" -or $_ -like "profil-*" })
$parallel = @($Groups | Where-Object { $timed -notcontains $_ })
if ($parallel) { Wait-Groups @($parallel | ForEach-Object { Start-Group $_ }) }
foreach ($t in $timed) { Wait-Groups @(Start-Group $t) }
Write-Output $(if ($failed) { "ERGEBNIS: $failed Gruppe(n) fehlgeschlagen" } else { 'ERGEBNIS: alles ok' })
exit $failed
