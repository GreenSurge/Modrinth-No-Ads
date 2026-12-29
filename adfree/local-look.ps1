# Makes the app on THIS PC look like the regular Modrinth App: official logo in
# the title bar, official icon and name on your shortcuts.
# Everything stays on this PC. The published build doesn't include any of it.
#   powershell -ExecutionPolicy Bypass -File adfree\local-look.ps1
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent

# 1. Title bar logo, taken from your copy of Modrinth's code.
$vue = [IO.File]::ReadAllText("$root\packages\ui\src\components\brand\TextLogo.vue")
$svg = [regex]::Match($vue, '(?s)<svg.*?</svg>').Value
if (-not $svg) { throw "Couldn't find the logo in Modrinth's code." }
$svg = $svg -replace '\s:class="[^"]*"', ''
$data = Join-Path ([Environment]::GetFolderPath('ApplicationData')) 'ModrinthApp'
if (-not (Test-Path "$data\app.db")) { throw "Couldn't find Modrinth's data folder at $data." }
$dir = Join-Path $data 'branding'
New-Item -ItemType Directory -Force $dir | Out-Null
[IO.File]::WriteAllText("$dir\logo-dark.svg", $svg.Replace('currentColor', '#ffffff').Replace('var(--color-brand)', '#1bd96a'))
[IO.File]::WriteAllText("$dir\logo-light.svg", $svg.Replace('currentColor', '#1a202c').Replace('var(--color-brand)', '#00af5c'))
$mark = [IO.File]::ReadAllText("$root\packages\assets\branding\logo.svg")
[IO.File]::WriteAllText("$dir\mark.svg", ($mark -replace 'currentColor|var\(--[\w-]+\)', '#1bd96a'))
Copy-Item -LiteralPath "$root\apps\app\icons\128x128@2x.png" "$dir\taskbar.png" -Force
Write-Host "Title bar and taskbar logos saved in $dir" -ForegroundColor Green

# 2. Shortcuts.
$ico = "$root\apps\app\icons\icon.ico"
$shell = New-Object -ComObject WScript.Shell
foreach ($place in [Environment]::GetFolderPath('Desktop'), [Environment]::GetFolderPath('Programs')) {
	foreach ($link in @(Get-ChildItem $place -Recurse -Filter 'No-Ads Launcher.lnk' -ErrorAction SilentlyContinue)) {
		$new = Join-Path $link.DirectoryName 'Modrinth App.lnk'
		if (Test-Path $new) {
			if ($shell.CreateShortcut($new).TargetPath -eq $shell.CreateShortcut($link.FullName).TargetPath) {
				Remove-Item $link.FullName
				Write-Host "Already set up: $new" -ForegroundColor Green
			} else {
				Write-Host "Skipped, another Modrinth App shortcut is there: $new" -ForegroundColor Yellow
			}
			continue
		}
		$shortcut = $shell.CreateShortcut($link.FullName)
		$shortcut.IconLocation = "$ico,0"
		$shortcut.Save()
		Rename-Item $link.FullName 'Modrinth App.lnk'
		Write-Host "Shortcut updated: $new" -ForegroundColor Green
	}
}
