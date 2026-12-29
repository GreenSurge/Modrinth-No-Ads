# One-time setup. Run from anywhere:
#   powershell -ExecutionPolicy Bypass -File adfree\setup.ps1
#
# Makes the update-signing key, stores it in your GitHub repo's secrets, pushes
# the no-ads build files to your fork (adding .github\workflows\adfree.yml and
# removing Modrinth's own workflows) and starts the first build.
$ErrorActionPreference = 'Stop'
$repo = 'GreenSurge/Modrinth-No-Ads'
$root = Split-Path $PSScriptRoot -Parent
Set-Location $root

# Lets git work here even if Windows thinks another account owns the folder.
# Applies to this run only.
$env:GIT_CONFIG_COUNT = '1'
$env:GIT_CONFIG_KEY_0 = 'safe.directory'
$env:GIT_CONFIG_VALUE_0 = $root -replace '\\', '/'

function Check($what) { if ($LASTEXITCODE -ne 0) { throw "$what failed." } }

foreach ($tool in 'git', 'node', 'gh') {
	if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) {
		$hint = if ($tool -eq 'gh') { ' Install it with: winget install GitHub.cli   then open a new terminal.' } else { '' }
		throw "$tool isn't installed.$hint"
	}
}

# Sign in, with permission to push workflow files.
$scopes = cmd /c "gh auth status 2>&1" | Out-String
if ($scopes -notmatch 'Logged in') {
	gh auth login --hostname github.com --git-protocol https --web --scopes workflow; Check 'GitHub sign-in'
} elseif ($scopes -notmatch "'workflow'") {
	gh auth refresh --hostname github.com --scopes workflow; Check 'GitHub permission'
}
gh auth setup-git; Check 'Git sign-in'

# Signing key. Kept outside the repo. Losing it means one manual reinstall.
$keyDir = Join-Path $env:USERPROFILE '.modrinth-no-ads'
$key = Join-Path $keyDir 'update.key'
$pass = Join-Path $keyDir 'password.txt'
if (-not (Test-Path $key)) {
	New-Item -ItemType Directory -Force $keyDir | Out-Null
	$password = [guid]::NewGuid().ToString('N')
	[IO.File]::WriteAllText($pass, $password)
	npx --yes '@tauri-apps/cli@2' signer generate --ci --write-keys $key --password $password | Out-Null
	Check 'Making the signing key'
}
cmd /c "gh secret set TAURI_SIGNING_PRIVATE_KEY -R $repo < `"$key`""; Check 'Saving the signing key'
cmd /c "gh secret set TAURI_SIGNING_PRIVATE_KEY_PASSWORD -R $repo < `"$pass`""; Check 'Saving the key password'
Copy-Item "$key.pub" (Join-Path $PSScriptRoot 'updater.pub') -Force

# Put the build workflow where GitHub looks for it.
git config core.fileMode false
Copy-Item (Join-Path $PSScriptRoot 'workflow.yml') .github\workflows\adfree.yml -Force

# Modrinth's own workflows need their servers and would only fail here.
Get-ChildItem .github\workflows -Filter *.yml | Where-Object Name -ne 'adfree.yml' | ForEach-Object {
	git rm -q --ignore-unmatch -- ".github/workflows/$($_.Name)"; Check 'Removing an unused workflow'
}

git config user.name GreenSurge
git config user.email GreenSurge@users.noreply.github.com
git add -- adfree .github/workflows/adfree.yml; Check 'git add'
git diff --cached --quiet
if ($LASTEXITCODE -ne 0) { git commit -q -m 'Add no-ads build'; Check 'Commit' }
git push origin HEAD:main; Check 'Push'

# Forks start with Actions turned off.
'{"enabled":true,"allowed_actions":"all"}' | gh api -X PUT "repos/$repo/actions/permissions" --input - | Out-Null
Start-Sleep 5
cmd /c "gh workflow enable adfree.yml -R $repo 2>nul"
gh workflow run adfree.yml -R $repo
if ($LASTEXITCODE -ne 0) {
	Write-Host "`nOne click left: on the page that opens, turn on workflows, open 'No-ads build', then press Run workflow." -ForegroundColor Yellow
	Start-Process "https://github.com/$repo/actions"
	exit
}
Write-Host "`nBuild started. When it finishes, the installer is at https://github.com/$repo/releases/latest" -ForegroundColor Green
