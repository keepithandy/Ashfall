param(
    [string]$Version = 'pass-01',
    [string]$BeforePrefix = 'before',
    [string]$AfterPrefix = 'after',
    [int]$ExpectedViews = 23,
    [ValidateSet('residential','vehicles')][string]$ReviewKind = 'residential',
    [string]$BaselineRevision = '58a91448a1faf18265ee9d6bd593dd3c9b3f8106'
)
$ErrorActionPreference = 'Stop'
if ($Version -notmatch '^[a-zA-Z0-9-]+$') { throw 'Invalid review version' }
Add-Type -AssemblyName System.Drawing
$project = Split-Path -Parent $PSScriptRoot
$destination = Join-Path $project "docs\production-assets\$Version"
New-Item -ItemType Directory -Force -Path $destination | Out-Null
$font = [Drawing.Font]::new('Segoe UI',10)
$background = [Drawing.Color]::FromArgb(23,29,29)
$manifest = [ordered]@{ baseline = $BaselineRevision; kind = $ReviewKind; sheets = @(); frames = @() }
foreach ($mode in @('night','day')) {
    $before = Join-Path $project "receipts\overhaul\$BeforePrefix-$mode"
    $after = Join-Path $project "receipts\overhaul\$AfterPrefix-$mode"
    $baselineCapture = Get-Content -Raw (Join-Path $before 'capture-manifest.json') | ConvertFrom-Json
    $candidateCapture = Get-Content -Raw (Join-Path $after 'capture-manifest.json') | ConvertFrom-Json
    if ($baselineCapture.views.Count -ne $ExpectedViews -or $candidateCapture.views.Count -ne $ExpectedViews) { throw "Expected all $ExpectedViews matched review views" }
    Copy-Item (Join-Path $before 'capture-manifest.json') (Join-Path $destination "before-$mode.json")
    Copy-Item (Join-Path $after 'capture-manifest.json') (Join-Path $destination "after-$mode.json")
    $groups = if ($ReviewKind -eq 'vehicles') { @('vehiclefronts','vehiclerears','vehiclesides','vehiclecabins','vehiclewheels','vehicleoverhead','world') } elseif ($ExpectedViews -gt 23) { @('houses','sides','rears','rooms','roofs','furniture','joinery','world') } else { @('houses','world') }
    foreach ($group in $groups) {
        $views = @($candidateCapture.views | Where-Object {
            $view = $_.view
            switch ($group) {
                'houses' { $view.StartsWith('house-') }
                'sides' { $view.StartsWith('side-') }
                'rears' { $view.StartsWith('rear-') }
                'rooms' { $view.StartsWith('interior-') -or $view.StartsWith('bathroom-') }
                'roofs' { $view.StartsWith('roof-') }
                'furniture' { $view.StartsWith('furniture-') }
                'joinery' { $view.StartsWith('joinery-') }
                'vehiclefronts' { $view.StartsWith('vehiclefront-') }
                'vehiclerears' { $view.StartsWith('vehiclerear-') }
                'vehiclesides' { $view.StartsWith('vehicleside-') }
                'vehiclecabins' { $view.StartsWith('vehiclecabin-') }
                'vehiclewheels' { $view.StartsWith('vehiclewheel-') }
                'vehicleoverhead' { $view.StartsWith('vehicleoverhead-') }
                'world' { if ($ExpectedViews -gt 23) { $view -match '^0[1-6]-' } else { !$view.StartsWith('house-') } }
            }
        })
        $rows = [int][Math]::Ceiling($views.Count/2.0)
        $sheet = [Drawing.Bitmap]::new($(if ($views.Count -eq 1) { 800 } else { 1600 }),$rows*250)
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
                $keepOriginal = if ($ReviewKind -eq 'vehicles') {
                    ($mode -eq 'night' -and $name -in @('vehiclefront-SouthParkedSaloon','vehiclewheel-SouthParkedSaloon','vehiclecabin-GardenHatchback')) -or ($mode -eq 'day' -and $name -in @('vehiclefront-NorthernDeliveryVan','vehiclerear-NorthernDeliveryVan','vehiclewheel-FarmTractor','vehiclecabin-GardenHatchback'))
                } else {
                    ($mode -eq 'night' -and $name -in @('01-arrival','03-woodland','02-vehicle','interior-SouthWhiteYard','joinery-BlueSillSouth','bathroom-SouthWhiteYard')) -or ($mode -eq 'day' -and $name -in @('interior-SouthWhiteYard','roof-SouthWhiteYard','roof-BrickAndLeanTo','joinery-BlueSillSouth','joinery-SouthWhiteYard'))
                }
                if ($keepOriginal) {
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
Write-Output "Archived $($manifest.frames.Count) frame hashes and $($manifest.sheets.Count) contact sheets: $destination"
