param(
    [string]$AddOns = 'C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns',
    [switch]$VerifyOnly
)
$ErrorActionPreference = 'Stop'
$source = (Resolve-Path (Join-Path $PSScriptRoot '..\ForeverNotices')).Path
$root = (Resolve-Path -LiteralPath $AddOns).Path
$target = Join-Path $root 'ForeverNotices'
if ((Get-Item -LiteralPath $root).Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'AddOns root is a reparse point.' }
$files = @('ForeverNotices.toc','ForeverNoticesIcon.tga') + @(Get-Content (Join-Path $source 'ForeverNotices.toc') | Where-Object { $_.Trim() -and -not $_.StartsWith('#') } | ForEach-Object { $_.Trim() })
foreach ($f in $files) {
    if ([IO.Path]::GetFileName($f) -ne $f) { throw "Unsupported manifest path: $f" }
    $item = Get-Item -LiteralPath (Join-Path $source $f)
    if ($item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw "Invalid source: $f" }
}
if (Test-Path -LiteralPath $target) {
    $item = Get-Item -LiteralPath $target
    if (-not $item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw 'Unsafe runtime target.' }
    foreach ($item in Get-ChildItem -LiteralPath $target -Force) {
        if ($item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $item.Name -notin $files) { throw "Unexpected runtime entry: $($item.Name). Resolve manually before proceeding." }
    }
}
if (-not $VerifyOnly) {
    if (Get-Process -Name 'Wow','wow_loader' -ErrorAction SilentlyContinue) { throw 'Close World of Warcraft before installing.' }
    if (Test-Path -LiteralPath $target) {
        $backup = Join-Path $env:TEMP ('ForeverNotices-backup-' + [guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Path $backup | Out-Null
        foreach ($item in Get-ChildItem -LiteralPath $target -Force) { Copy-Item -LiteralPath $item.FullName -Destination $backup }
        Write-Host "Previous runtime backed up to $backup"
    } else { New-Item -ItemType Directory -Path $target | Out-Null }
    foreach ($f in $files) { Copy-Item -LiteralPath (Join-Path $source $f) -Destination (Join-Path $target $f) -Force }
}
foreach ($f in $files) {
    $dest = Join-Path $target $f
    if (-not (Test-Path -LiteralPath $dest -PathType Leaf)) { throw "Missing runtime file: $dest" }
    if ((Get-FileHash -LiteralPath (Join-Path $source $f)).Hash -ne (Get-FileHash -LiteralPath $dest).Hash) { throw "Hash mismatch: $f" }
}
Write-Host "Verified $($files.Count) files at $target"

