# Project Rename-And-Replace

Simple script to rename source code repos recursively

## How to use

1) Dry run first (no changes):

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\Rename-And-Replace.ps1 -RootPath . -Search "OriginalName" -Replace "NewName" -DryRun
```

2) Execute with backups:
```powershell
.\Rename-And-Replace.ps1 -RootPath . -Search "OriginalName" -Replace "NewName" -Backup
```

3) Case-sensitive literal match (rarely needed):
```powershell
.\Rename-And-Replace.ps1 -Search "OriginalName" -Replace "NewName" -CaseSensitive
```

4) Treat Search as regex (advanced):
```powershell
.\Rename-And-Replace.ps1 -Search "Original[-_]?Name" -Replace "NewName" -UseRegex
```

5) Include more file types or all text:
```powershell
.\Rename-And-Replace.ps1 -Search "OriginalName" -Replace "NewName" -Extensions *.cs,*.csproj,*.sln,*.ts,*.tsx,*.json,*.xml,*.md
```

6) Exclude extra folders:
```powershell
.\Rename-And-Replace.ps1 -Search "OriginalName" -Replace "NewName" -ExcludeDirs ".git","bin","obj",".vs","node_modules","dist","build"
```