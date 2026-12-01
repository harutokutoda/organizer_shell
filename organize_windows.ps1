# Organize files into folders by extension (Windows PowerShell 5.1+ / PowerShell 7).
# Usage: organize_windows.ps1 [directory] [--dry-run] [--yes] [--no-backup] [--quiet]
param(
    [Parameter(Position = 0)][string]$Path,
    [switch]$DryRun, [switch]$Yes, [switch]$NoBackup, [switch]$Quiet
)
$extra = @($args)
if ($Path -like "-*") { $extra = @($Path) + $extra; $Path = "" }
if ($extra -contains "--dry-run")   { $DryRun = $true }
if ($extra -contains "--yes" -or $extra -contains "-y") { $Yes = $true }
if ($extra -contains "--no-backup") { $NoBackup = $true }
if ($extra -contains "--quiet")     { $Quiet = $true }

if (-not $Path) { $Path = (Get-Location).Path }
if (-not (Test-Path -LiteralPath $Path -PathType Container)) {
    Write-Error "'$Path' is not a valid directory"; exit 1
}
$Path = (Resolve-Path -LiteralPath $Path).Path
if ($PSScriptRoot -and $Path.TrimEnd('\') -ieq $PSScriptRoot.TrimEnd('\')) {
    Write-Error "Refusing to organize the tool's own folder ($Path)."; exit 1
}

$map = @{
    Images        = "jpg","jpeg","png","gif","bmp","svg","webp","tiff","ico"
    Documents     = "pdf","doc","docx","txt","odt","rtf","md"
    Spreadsheets  = "xls","xlsx","csv","ods"
    Presentations = "ppt","pptx","odp"
    Audio         = "mp3","wav","flac","aac","ogg","m4a"
    Video         = "mp4","mkv","mov","avi","wmv","flv","webm"
    Archives      = "zip","rar","7z","tar","gz","bz2"
    Code          = "py","js","ts","java","c","cpp","h","html","css","json","sh","go","rb"
    Executables   = "exe","msi","apk","dmg","app"
}
$lookup = @{}
foreach ($cat in $map.Keys) { foreach ($e in $map[$cat]) { $lookup[$e] = $cat } }
function Get-Folder($file) {
    $ext = $file.Extension.TrimStart(".").ToLower()
    if ($ext -and $lookup.ContainsKey($ext)) { $lookup[$ext] } else { "Other" }
}

$files = @(Get-ChildItem -LiteralPath $Path -File)
if ($files.Count -eq 0) { Write-Host "Nothing to organize in $Path"; exit 0 }

if ($DryRun -or -not $Yes) {
    Write-Host "Folder: $Path"
    foreach ($f in $files) { Write-Host "  $($f.Name) -> $(Get-Folder $f)/" }
}
if ($DryRun) { Write-Host "[DRY RUN] $($files.Count) file(s) would be organized."; exit 0 }

if (-not $Yes) {
    $msg = "Organize $($files.Count) file(s)?"
    if (-not $NoBackup) { $msg += " A backup will be saved first." }
    $answer = Read-Host "$msg [y/N]"
    if ($answer -notmatch '^(y|yes)$') { Write-Host "Cancelled. Nothing was changed."; exit 0 }
}

if (-not $NoBackup) {
    $bdir = Join-Path $Path (".organizer_backup_" + (Get-Date -Format "yyyyMMdd_HHmmss"))
    try {
        New-Item -ItemType Directory -Path $bdir -ErrorAction Stop | Out-Null
        foreach ($f in $files) { Copy-Item -LiteralPath $f.FullName -Destination $bdir -ErrorAction Stop }
    } catch { Write-Error "Backup failed. Aborting, nothing moved."; exit 1 }
    Write-Host "Backup saved: $bdir"
}

$count = 0
foreach ($f in $files) {
    $folder = Get-Folder $f
    $destDir = Join-Path $Path $folder
    if (-not (Test-Path -LiteralPath $destDir)) { New-Item -ItemType Directory -Path $destDir | Out-Null }
    $target = Join-Path $destDir $f.Name
    $n = 1
    while (Test-Path -LiteralPath $target) {
        $target = Join-Path $destDir ("{0}_{1}{2}" -f $f.BaseName, $n, $f.Extension); $n++
    }
    Move-Item -LiteralPath $f.FullName -Destination $target
    if (-not $Quiet) { Write-Host "Moved: $($f.Name) -> $folder/$(Split-Path $target -Leaf)" }
    $count++
}
Write-Host "Done. $count file(s) organized."
