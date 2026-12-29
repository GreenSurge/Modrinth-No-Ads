# Modrinth App without ads

Unofficial build of the [Modrinth App](https://github.com/modrinth/code). Not affiliated with or endorsed by Modrinth.

## Setup (once)

1. Run `powershell -ExecutionPolicy Bypass -File adfree\setup.ps1`. It needs git, Node and the GitHub CLI.
2. When the build finishes, install it from this repo's latest release. Windows may warn about an unknown publisher because the build has no paid certificate.
3. Close the official app and use this one. It uses the same data folder, so instances and logins carry over.

Back up `%APPDATA%\ModrinthApp` before the first launch. If you uninstall the official app, leave any "delete app data" box unticked, or it deletes your instances and worlds.

## Replacing the official app

If the official Modrinth App is installed, the installer offers to uninstall it and keeps all instances, worlds and logins. It then asks whether to keep the Modrinth name and logo. If they say yes, their shortcut is called Modrinth App, and it and the title bar use the logo copied from that existing install. No logo ships with this build.

## Local look (optional)

`local-look.ps1` puts Modrinth's own logo in the title bar and on your shortcuts, on your PC only. The published build keeps its own name and icon because Modrinth's branding isn't covered by the licence. Delete the `branding` folder in the app's data folder to undo the title bar.

## How it stays ad-free

- `.github/workflows/adfree.yml` (setup copies it from `workflow.yml` here) checks for a new Modrinth version every 6 hours.
- `patch.mjs` removes the ads, then the workflow builds, signs and publishes the new version here.
- The app's updater looks at this repo instead of Modrinth, so an official update can't bring the ads back.
- If Modrinth changes the ad code, `patch.mjs` stops the build and GitHub emails you. The installed app stays on the last good version until the patch is updated.

The signing key is in `%USERPROFILE%\.modrinth-no-ads`. Keep it private and backed up. The app only accepts updates signed with it.

Licence: GPL-3.0, same as the Modrinth App.
