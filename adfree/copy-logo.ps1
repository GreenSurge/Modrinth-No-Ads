# Run by the installer, only if the person said yes: copies the icon out of the
# official app they already have. Nothing is downloaded or uploaded.
param([string]$Exe, [string]$Dir)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
Add-Type -Namespace NoAds -Name Native -MemberDefinition @'
[DllImport("user32.dll", CharSet = CharSet.Unicode)]
public static extern uint PrivateExtractIcons(string file, int index, int cx, int cy, IntPtr[] icons, uint[] ids, uint count, uint flags);
[DllImport("user32.dll")]
public static extern bool DestroyIcon(IntPtr icon);
'@
$icons = New-Object IntPtr[] 1
$ids = New-Object 'UInt32[]' 1
$found = [NoAds.Native]::PrivateExtractIcons($Exe, 0, 256, 256, $icons, $ids, 1, 0)
if ($found -lt 1 -or $icons[0] -eq [IntPtr]::Zero) { exit 1 }
$icon = [Drawing.Icon]::FromHandle($icons[0])
$bitmap = $icon.ToBitmap()
New-Item -ItemType Directory -Force $Dir | Out-Null
$bitmap.Save((Join-Path $Dir 'icon.png'), [Drawing.Imaging.ImageFormat]::Png)
$bitmap.Dispose(); $icon.Dispose()
[NoAds.Native]::DestroyIcon($icons[0]) | Out-Null
exit 0
