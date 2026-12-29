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
function Get-Png([int]$Size) {
	$icons = New-Object IntPtr[] 1
	$ids = New-Object 'UInt32[]' 1
	$found = [NoAds.Native]::PrivateExtractIcons($Exe, 0, $Size, $Size, $icons, $ids, 1, 0)
	if ($found -lt 1 -or $icons[0] -eq [IntPtr]::Zero) { return $null }
	$icon = [Drawing.Icon]::FromHandle($icons[0])
	$bitmap = $icon.ToBitmap()
	$stream = New-Object IO.MemoryStream
	$bitmap.Save($stream, [Drawing.Imaging.ImageFormat]::Png)
	$bitmap.Dispose(); $icon.Dispose()
	[NoAds.Native]::DestroyIcon($icons[0]) | Out-Null
	return , $stream.ToArray()
}

$large = Get-Png 256
if (-not $large) { exit 1 }
New-Item -ItemType Directory -Force $Dir | Out-Null
[IO.File]::WriteAllBytes((Join-Path $Dir 'icon.png'), $large)

# The same icon as an .ico file, for shortcuts.
$sizes = 16, 24, 32, 48, 256
$images = @()
foreach ($size in $sizes) {
	$png = if ($size -eq 256) { $large } else { Get-Png $size }
	if ($png) { $images += , @{ Size = $size; Data = $png } }
}
$file = New-Object IO.MemoryStream
$writer = New-Object IO.BinaryWriter $file
$writer.Write([uint16]0); $writer.Write([uint16]1); $writer.Write([uint16]$images.Count)
$offset = 6 + 16 * $images.Count
foreach ($image in $images) {
	$edge = [byte]($image.Size % 256) # 256 is stored as 0
	$writer.Write($edge); $writer.Write($edge); $writer.Write([byte]0); $writer.Write([byte]0)
	$writer.Write([uint16]1); $writer.Write([uint16]32)
	$writer.Write([uint32]$image.Data.Length); $writer.Write([uint32]$offset)
	$offset += $image.Data.Length
}
foreach ($image in $images) { $writer.Write([byte[]]$image.Data) }
$writer.Flush()
[IO.File]::WriteAllBytes((Join-Path $Dir 'shortcut.ico'), $file.ToArray())
exit 0
