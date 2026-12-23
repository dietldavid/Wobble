# Setzt Bilder aus shots/ zu einem Bogen zusammen: contact.ps1 ziel.png bild1 bild2 ...
param([string]$Out, [Parameter(ValueFromRemainingArguments = $true)][string[]]$Names)
Add-Type -AssemblyName System.Drawing
$dir = Join-Path (Split-Path $PSScriptRoot) 'shots'
$w = 800; $h = 450; $cols = 2
$rows = [Math]::Ceiling($Names.Count / $cols)
$sheet = New-Object Drawing.Bitmap ($w * $cols), ($h * $rows)
$g = [Drawing.Graphics]::FromImage($sheet)
$g.InterpolationMode = 'HighQualityBicubic'
for ($i = 0; $i -lt $Names.Count; $i++) {
    $img = [Drawing.Image]::FromFile((Join-Path $dir "$($Names[$i]).png"))
    $g.DrawImage($img, ($i % $cols) * $w, [Math]::Floor($i / $cols) * $h, $w, $h)
    $img.Dispose()
}
$g.Dispose(); $sheet.Save((Join-Path $dir $Out)); $sheet.Dispose()
