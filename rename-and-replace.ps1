<#
.SYNOPSIS
  Recursively rename files/folders and replace file contents by string or regex.

.PARAMETER RootPath
  Root folder (default: current directory).

.PARAMETER Search
  Text (or regex) to search for in names and file contents.

.PARAMETER Replace
  Replacement text.

.PARAMETER UseRegex
  Treat Search as a regex (default: literal match).

.PARAMETER CaseSensitive
  Case-sensitive matching (default: case-insensitive).

.PARAMETER Extensions
  File patterns to process for content replacement (default: common text/code).

.PARAMETER ExcludeDirs
  Directory names to skip (default: .git, bin, obj, .vs, node_modules).

.PARAMETER Backup
  If set, create a .bak copy before modifying file content.

.PARAMETER DryRun
  If set, only print planned changes, make no modifications.
#>

param(
    [string]$RootPath = ".",
    [Parameter(Mandatory=$true)][string]$Search,
    [Parameter(Mandatory=$true)][string]$Replace,
    [switch]$UseRegex,
    [switch]$CaseSensitive,
    [string[]]$Extensions = @("*.cs","*.csproj","*.sln","*.json","*.xml","*.md","*.yml","*.yaml","*.ps1","*.bat","*.config","*.txt"),
    [string[]]$ExcludeDirs = @(".git","bin","obj",".vs","node_modules",".idea",".venv"),
    [switch]$Backup,
    [switch]$DryRun
)

# Resolve options
$pattern = if ($UseRegex) { $Search } else { [Regex]::Escape($Search) }
$regexOptions = if ($CaseSensitive) { [System.Text.RegularExpressions.RegexOptions]::None }
                else { [System.Text.RegularExpressions.RegexOptions]::IgnoreCase }

function Should-ExcludePath {
    param([string]$Path)
    foreach ($ex in $ExcludeDirs) {
        if ($Path -split '[\\/]' -contains $ex) { return $true }
    }
    return $false
}

Write-Host "🔎 Root     : $((Resolve-Path $RootPath).Path)"
Write-Host "🔎 Search   : $Search   (Regex: $($UseRegex.IsPresent))"
Write-Host "🔎 Replace  : $Replace"
Write-Host "🔎 Case     : $([string]::Join('', @($CaseSensitive ? 'Sensitive' : 'Insensitive')))"
Write-Host "🔎 Exts     : $([string]::Join(', ', $Extensions))"
Write-Host "🔎 Exclude  : $([string]::Join(', ', $ExcludeDirs))"
Write-Host "🔎 Backup   : $($Backup.IsPresent)"
Write-Host "🔎 DryRun   : $($DryRun.IsPresent)`n"

# -----------------------------
# Step 1: Rename directories and files (deepest-first)
# -----------------------------
# Gather items whose names match the search pattern
$allItems = Get-ChildItem -Path $RootPath -Recurse -Force -ErrorAction SilentlyContinue
$renameItems = $allItems |
    Where-Object {
        -not $_.PSIsContainer -or $_.PSIsContainer
    } |
    Where-Object {
        -not (Should-ExcludePath $_.FullName)
    } |
    Where-Object {
        [Regex]::IsMatch($_.Name, $pattern, $regexOptions)
    } |
    Sort-Object { $_.FullName.Split([IO.Path]::DirectorySeparatorChar).Count } -Descending  # deepest first

foreach ($item in $renameItems) {
    $dir = Split-Path $item.FullName -Parent
    $newName = [Regex]::Replace($item.Name, $pattern, $Replace, $regexOptions)
    if ($newName -ne $item.Name) {
        $newPath = Join-Path $dir $newName
        Write-Host "🗂  Rename: $($item.FullName)  →  $newPath"
        if (-not $DryRun) {
            try {
                Rename-Item -LiteralPath $item.FullName -NewName $newName -Force
            } catch {
                Write-Warning "⚠️  Failed to rename: $($item.FullName) — $_"
            }
        }
    }
}

# -----------------------------
# Step 2: Replace contents in files (by extension)
# -----------------------------
foreach ($ext in $Extensions) {
    $files = Get-ChildItem -Path $RootPath -Recurse -File -Include $ext -ErrorAction SilentlyContinue |
        Where-Object { -not (Should-ExcludePath $_.FullName) }

    foreach ($f in $files) {
        $path = $f.FullName

        # Read as text (skip likely binary/unreadable)
        $content = $null
        try {
            $content = Get-Content -LiteralPath $path -Raw -ErrorAction Stop
        } catch {
            continue
        }

        if ([Regex]::IsMatch($content, $pattern, $regexOptions)) {
            Write-Host "📝 Edit  : $path"
            if ($DryRun) { continue }

            if ($Backup) {
                try { Copy-Item -LiteralPath $path -Destination "$path.bak" -Force } catch {}
            }

            $newContent = [Regex]::Replace($content, $pattern, $Replace, $regexOptions)
            try {
                Set-Content -LiteralPath $path -Value $newContent -Encoding UTF8
            } catch {
                Write-Warning "⚠️  Failed to write: $path — $_"
            }
        }
    }
}

Write-Host "`n✅ Done."
