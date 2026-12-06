param([string]$Version = 'pass-01')
$ErrorActionPreference = 'Stop'
if ($Version -notmatch '^[a-zA-Z0-9-]+$') { throw 'Invalid review version' }
Add-Type -AssemblyName System.Drawing
$project = Split-Path -Parent $PSScriptRoot
$destination = Join-Path $project "docs\production-assets\$Version"
New-Item -ItemType Directory -Force -Path $destination | Out-Null
$font = [Drawing.Font]::new('Segoe UI',10)
$background = [Drawing.Color]::FromArgb(23,29,29)
$manifest = [ordered]@{ baseline = '58a91448a1faf18265ee9d6bd593dd3c9b3f8106'; sheets = @(); frames = @() }
foreach ($mode in @('night','day')) {
    $before = Join-Path $project "receipts\overhaul\before-$mode"
    $after = Join-Path $project "receipts\overhaul\after-$mode"
    $baselineCapture = Get-Content -Raw (Join-Path $before 'capture-manifest.json') | ConvertFrom-Json
    $candidateCapture = Get-Content -Raw (Join-Path $after 'capture-manifest.json') | ConvertFrom-Json
    if ($baselineCapture.views.Count -ne 23 -or $candidateCapture.views.Count -ne 23) { throw 'Expected all 23 matched review views' }
    Copy-Item (Join-Path $before 'capture-manifest.json') (Join-Path $destination "before-$mode.json")
    Copy-Item (Join-Path $after 'capture-manifest.json') (Join-Path $destination "after-$mode.json")
    foreach ($group in @('houses','world')) {
        $views = @($candidateCapture.views | Where-Object { if ($group -eq 'houses') { $_.view.StartsWith('house-') } else { !$_.view.StartsWith('house-') } })
        $rows = [int][Math]::Ceiling($views.Count/2.0)
        $sheet = [Drawing.Bitmap]::new(1600,$rows*250)
        $canvas = [Drawing.Graphics]::FromImage($sheet)
        $canvas.Clear($background)
        $canvas.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        for ($index=0; $index -lt $views.Count; $index++) {
            $name = $views[$index].view
            $baselineView = @($baselineCapture.views | Where-Object { $_.view -eq $name })[0]
            if (($baselineView.camera -join ',') -ne ($views[$index].camera -join ',') -or ($baselineView.target -join ',') -ne ($views[$index].target -join ',')) { throw "Unmatched camera: $name" }
            $row = [int][Math]::Floor($index/2.0)
            $column = ($index%2)*2
            foreach ($stage in @('before','after')) {
                $source = Join-Path $(if ($stage -eq 'before') { $before } else { $after }) "$name.png"
                $bitmap = [Drawing.Image]::FromFile($source)
                $x = ($column + $(if ($stage -eq 'after') { 1 } else { 0 }))*400
                $y = $row*250
                $canvas.DrawString("$stage / $name",$font,[Drawing.Brushes]::White,$x+7,$y+3)
                $canvas.DrawImage($bitmap,[Drawing.Rectangle]::new($x,$y+25,400,225))
                $bitmap.Dispose()
                $manifest.frames += [ordered]@{ mode=$mode; stage=$stage; view=$name; sha256=(Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash.ToLower() }
                if (($mode -eq 'night' -and $name -in @('01-arrival','03-woodland','02-vehicle','interior-SouthWhiteYard')) -or ($mode -eq 'day' -and $name -eq 'interior-SouthWhiteYard')) {
                    Copy-Item -LiteralPath $source -Destination (Join-Path $destination "$stage-$mode-$name.png")
                }
            }
        }
        $filename = "$mode-$group.png"
        $sheet.Save((Join-Path $destination $filename),[Drawing.Imaging.ImageFormat]::Png)
        $canvas.Dispose()
        $sheet.Dispose()
        $manifest.sheets += $filename
    }
}
$font.Dispose()
$manifest | ConvertTo-Json -Depth 10 | Set-Content -Encoding utf8 (Join-Path $destination 'review-index.json')
Write-Output "Archived 92 frame hashes, 4 contact sheets and 10 original PNGs: $destination"
