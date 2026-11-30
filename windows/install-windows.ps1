# Windows entry points for the rig (optional). Run in PowerShell AFTER install.sh has run in WSL.
#
#   .\install-windows.ps1                       # distro Ubuntu-24.04
#   .\install-windows.ps1 -Distro Ubuntu-22.04
#
# It creates:
#   * %USERPROFILE%\.local\bin\rig.cmd   so "rig status", "rig start", ... work in PowerShell / cmd
#   * Start Menu entries "Start Rig", "Stop Rig" and "Rig Dashboard" (press Win, type the name)
# It changes nothing else, and it is safe to run again.
param(
    [string]$Distro = "Ubuntu-24.04",
    [string]$RigHome = ""
)
$ErrorActionPreference = "Stop"

$linuxHome = (wsl.exe -d $Distro -e bash -c 'echo $HOME').Trim()
if (-not $linuxHome) { throw "Could not read the home folder of WSL distro '$Distro'. Check the name with: wsl -l -v" }
if (-not $RigHome) { $RigHome = "$linuxHome/rig" }
$rigScript = "$RigHome/rig"

$present = wsl.exe -d $Distro -e bash -c "test -f '$rigScript' && echo ok"
if ("$present" -notmatch "ok") { throw "The rig was not found at $rigScript. Run install.sh inside $Distro first." }

# 1. rig.cmd
$bin = Join-Path $env:USERPROFILE ".local\bin"
New-Item -ItemType Directory -Force $bin | Out-Null
$cmdText = "@echo off`r`nwsl.exe -d $Distro -e bash $rigScript %*`r`n"
Set-Content -Path (Join-Path $bin "rig.cmd") -Value $cmdText -Encoding ascii -NoNewline
Write-Host "Created $bin\rig.cmd"
if (($env:PATH -split ';') -notcontains $bin) {
    Write-Host "NOTE: $bin is not on your PATH. Add it (Settings > Environment Variables) to type 'rig' in PowerShell."
}

# 2. Start Menu shortcuts
$programs = [Environment]::GetFolderPath('Programs')
$shell = New-Object -ComObject WScript.Shell

$start = $shell.CreateShortcut("$programs\Start Rig.lnk")
$start.TargetPath = "$env:WINDIR\System32\wsl.exe"
$start.Arguments = "-d $Distro -e bash $rigScript start"
$start.Description = "Start the multi-agent rig"
$start.Save()

$stop = $shell.CreateShortcut("$programs\Stop Rig.lnk")
$stop.TargetPath = "$env:WINDIR\System32\cmd.exe"
$stop.Arguments = "/c wsl.exe -d $Distro -e bash $rigScript stop & pause"
$stop.Description = "Stop the multi-agent rig"
$stop.Save()

Set-Content -Path "$programs\Rig Dashboard.url" -Value ("[InternetShortcut]`r`nURL=http://localhost:5173") -Encoding ascii
Write-Host "Created Start Menu entries: Start Rig, Stop Rig, Rig Dashboard"
