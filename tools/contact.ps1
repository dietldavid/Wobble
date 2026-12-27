# Setzt Bilder aus shots/ zu einem Bogen zusammen: contact.ps1 ziel.png bild1 bild2 ...
param([string]$Out, [Parameter(ValueFromRemainingArguments = $true)][string[]]$Names)
Add-Type -AssemblyName System.Drawing
$dir = Join-Path (Split-Path $PSScriptRoot) 'shots'
$cols = if ($env:BOGEN_SPALTEN) { [int]$env:BOGEN_SPALTEN } else { 2 }
$w = [int](1600 / $cols); $h = [int]($w * 9 / 16)
$rows = [Math]::Ceiling($Names.Count / $cols)
$sheet = New-Object Drawing.Bitmap ($w * $cols), ($h * $rows)
$g = [Drawing.Graphics]::FromImage($sheet)
$g.InterpolationMode = 'HighQualityBicubic'
for ($i = 0; $i -lt $Names.Count; $i++) {
    $file = Join-Path $dir "$($Names[$i]).png"
    if (-not (Test-Path $file)) { $file = Join-Path $dir "$($Names[$i]).jpg" }
    if (-not (Test-Path $file)) { "fehlt: $($Names[$i])"; continue }
    $img = [Drawing.Image]::FromFile($file)
    $g.DrawImage($img, ($i % $cols) * $w, [Math]::Floor($i / $cols) * $h, $w, $h)
    $img.Dispose()
}
$g.Dispose(); $sheet.Save((Join-Path $dir $Out)); $sheet.Dispose()
