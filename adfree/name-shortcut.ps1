# Run by the installer, only if the person said yes to the Modrinth look: turns
# "No-Ads Launcher.lnk" in one folder into "Modrinth App.lnk" with the icon
# copied from the official app they had. Never touches another app's shortcut.
param([string]$Folder, [string]$Exe, [string]$Icon)
$ErrorActionPreference = 'Stop'
$shell = New-Object -ComObject WScript.Shell
$ours = Join-Path $Folder 'No-Ads Launcher.lnk'
$named = Join-Path $Folder 'Modrinth App.lnk'
if (-not (Test-Path -LiteralPath $ours)) { exit 0 }
if (-not (Test-Path -LiteralPath $Icon)) { exit 1 }
$link = $shell.CreateShortcut($ours)
if ($link.TargetPath -ne $Exe) { exit 1 }
if (Test-Path -LiteralPath $named) {
	if ($shell.CreateShortcut($named).TargetPath -ne $Exe) { exit 1 }
	Remove-Item -LiteralPath $named
}
$link.IconLocation = "$Icon,0"
$link.Save()
Move-Item -LiteralPath $ours $named
exit 0
