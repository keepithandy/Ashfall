param([string]$ExistingRecordings)
$ErrorActionPreference = 'Stop'
$Project = Split-Path -Parent $PSScriptRoot
$Manifest = Get-Content -LiteralPath (Join-Path $Project 'assets\audio\sources.json') -Raw | ConvertFrom-Json
if ($Manifest.format -ne 1 -or !$Manifest.assets) { throw 'Unrecognized audio manifest.' }
$Dest = Join-Path $Project 'assets\audio\recordings'
New-Item -ItemType Directory -Force -Path $Dest | Out-Null
function Test-Recording($Path, $Asset) {
    if (!(Test-Path -LiteralPath $Path -PathType Leaf)) { return $false }
    if ((Get-Item -LiteralPath $Path).Length -ne [long]$Asset.size) { return $false }
    $stream = [System.IO.File]::OpenRead($Path)
    try {
        $header = New-Object byte[] 4
        if ($stream.Read($header, 0, 4) -ne 4) { return $false }
        if ([System.Text.Encoding]::ASCII.GetString($header) -ne 'OggS') { return $false }
    } finally { $stream.Dispose() }
    $blob = & git -C $Project hash-object --no-filters -- $Path
    return ($LASTEXITCODE -eq 0 -and "$blob" -eq [string]$Asset.git_blob)
}
foreach ($asset in $Manifest.assets) {
    $name = [string]$asset.file
    if ($name -notmatch '^[A-Za-z0-9_-]+\.ogg$' -or $asset.commit -notmatch '^[a-f0-9]{40}$' -or $asset.git_blob -notmatch '^[a-f0-9]{40}$' -or $asset.repository -notmatch '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$') {
        throw 'Invalid audio manifest entry.'
    }
    $target = Join-Path $Dest $name
    if (Test-Recording $target $asset) { Write-Host "Verified $name"; continue }
    $temp = $target + '.tmp'
    try {
        $source = if ($ExistingRecordings) { Join-Path $ExistingRecordings $name } else { '' }
        if ($source -and (Test-Recording $source $asset)) {
            Copy-Item -LiteralPath $source -Destination $temp -Force
        } else {
            $url = "https://raw.githubusercontent.com/$($asset.repository)/$($asset.commit)/$($asset.path)"
            Invoke-WebRequest -Uri $url -UseBasicParsing -OutFile $temp -TimeoutSec 60
        }
        if (!(Test-Recording $temp $asset)) { throw "Audio integrity failure: $name" }
        Move-Item -LiteralPath $temp -Destination $target -Force
        Write-Host "Installed $name"
    } finally {
        if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Force }
    }
}
Write-Host "Verified $($Manifest.assets.Count) audio recordings."
