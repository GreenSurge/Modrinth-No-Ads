// Turns a clean checkout of modrinth/code into the no-ads build.
//
//   node patch.mjs <checkout> <version> <owner/repo> <updater public key>
//
// Every edit that matters must match exactly once. If Modrinth changes the ad code, this
// stops with an error, nothing gets published, and the installed app simply
// stays on the last good version.
import { appendFileSync, copyFileSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs'
import { dirname, join } from 'node:path'
import { fileURLToPath } from 'node:url'

const [root, version, repo, pubkey] = process.argv.slice(2)
if (!root || !/^\d+\.\d+\.\d+$/.test(version ?? '') || !/^[\w.-]+\/[\w.-]+$/.test(repo ?? '') || !pubkey) {
	console.error('Usage: node patch.mjs <checkout> <x.y.z> <owner/repo> <updater public key>')
	process.exit(1)
}

const here = dirname(fileURLToPath(import.meta.url))
const PRODUCT_NAME = 'No-Ads Launcher'

function edit(file, edits) {
	const path = join(root, file)
	let text = readFileSync(path, 'utf8')
	for (const [what, pattern, replacement, cosmetic] of edits) {
		const found = [...text.matchAll(new RegExp(pattern, 'gm'))].length
		if (found !== 1 && cosmetic) {
			console.log(`skip ${file}: ${what} (cosmetic, code changed)`)
			continue
		}
		if (found !== 1) {
			console.error(`PATCH FAILED: ${file}: "${what}" matched ${found} times, expected 1.`)
			console.error('Modrinth changed this code. Update adfree/patch.mjs to match.')
			process.exit(1)
		}
		text = text.replace(new RegExp(pattern, 'm'), () => replacement)
		console.log(`ok  ${file}: ${what}`)
	}
	writeFileSync(path, text)
}

function editJson(file, change) {
	const path = join(root, file)
	const data = JSON.parse(readFileSync(path, 'utf8'))
	change(data)
	writeFileSync(path, JSON.stringify(data, null, '\t') + '\n')
	console.log(`ok  ${file}`)
}

// 1. Interface: never show the ad slot or ask for ad consent.
edit('apps/app-frontend/src/App.vue', [
	['ad slot off', '^const showAd = computed\\([\\s\\S]*?^\\)$', 'const showAd = computed(() => false)'],
	['ad consent off', '^const adConsentAvailable = computed\\(.*\\)$', 'const adConsentAvailable = computed(() => false)'],
	['no extra sidebar width for ads', 'useSidebarSize\\(hasPlus\\)', 'useSidebarSize(() => true)', true],
	['no Modrinth+ upsell in the account menu', "(?<=href: 'https://modrinth\\.plus\\?app',\\n\\t\\ttarget: '_blank',\\n\\t\\ttone: 'purple',\\n\\t\\t)shown: !hasPlus\\.value,", 'shown: false,', true],
])

// 2. App core: the ad window can't open, even if something asks for it.
edit('apps/app/src/api/ads.rs', [
	['ad address removed', '^const AD_LINK: &str = "https://[^"]+";$', 'const AD_LINK: &str = "about:blank";\nconst ADS_ENABLED: bool = false;'],
	[
		'ad window blocked',
		'(?<=pub async fn init_ads_window<R: Runtime>\\([^)]*\\) -> crate::api::Result<\\(\\)> \\{\\n)',
		'    if !ADS_ENABLED {\n        return Ok(());\n    }\n\n',
	],
])
// This PC's own taskbar icon, if it has one. See local-look.ps1.
edit('apps/app/src/api/ads.rs', [
	[
		'local taskbar icon',
		'(?<=tauri::plugin::Builder::<R>::new\\("ads"\\)\\n)',
		'        .on_window_ready(|_window| {\n            #[cfg(windows)]\n            if _window.label() == "main" {\n                use_local_icon(&_window);\n            }\n        })\n',
		true,
	],
	['local taskbar icon code', '(?<=^const ADS_ENABLED: bool = false;\\n)', readFileSync(join(here, 'local-icon.rs'), 'utf8') + '\n'],
])

// 3. Updates come from this repo, signed with this repo's key, not from Modrinth.
editJson('apps/app/tauri-release.conf.json', (c) => {
	if (!c.plugins?.updater?.endpoints || !c.app?.security?.capabilities?.includes('updater')) {
		console.error('PATCH FAILED: the updater config moved.')
		process.exit(1)
	}
	delete c.bundle.windows?.signCommand
	c.bundle.createUpdaterArtifacts = true
	c.app.security.capabilities = c.app.security.capabilities.filter((x) => x !== 'ads')
	c.plugins.updater.pubkey = pubkey
	c.plugins.updater.endpoints = [`https://github.com/${repo}/releases/latest/download/latest.json`]
})

// 4. Own name and logo (Modrinth's licence doesn't cover their branding).
//    The identifier stays "ModrinthApp" so existing instances and logins carry over.
editJson('apps/app/tauri.conf.json', (c) => {
	if (c.identifier !== 'ModrinthApp') {
		console.error('PATCH FAILED: the app identifier changed, so your data folder would too.')
		process.exit(1)
	}
	c.productName = PRODUCT_NAME
	c.mainBinaryName = PRODUCT_NAME
	c.app.windows[0].title = PRODUCT_NAME
	c.app.security.assetProtocol.scope.push('$APPDATA/branding/*')
	c.app.security.capabilities = c.app.security.capabilities.filter((x) => x !== 'ads')
})
copyFileSync(join(here, 'logo.svg'), join(root, 'packages/assets/branding/logo.svg'))
copyFileSync(join(here, 'TextLogo.vue'), join(root, 'packages/ui/src/components/brand/TextLogo.vue'))
mkdirSync(join(root, 'apps/app-frontend/src/components/no-ads'), { recursive: true })
for (const file of ['branding.ts', 'NoAdsLogo.vue', 'NoAdsMark.vue']) copyFileSync(join(here, file), join(root, 'apps/app-frontend/src/components/no-ads', file))
edit('apps/app-frontend/src/app/shell/title-bar/index.vue', [
	['title bar logo', '<TextLogo class="[^"]*" />', '<NoAdsLogo />', true],
	['title bar logo import', '(?<=^<script setup lang="ts">\\n)', "import NoAdsLogo from '@/components/no-ads/NoAdsLogo.vue'\n", true],
	['unused import', 'IconButton, TextLogo, useVIntl', 'IconButton, useVIntl', true],
])
edit('apps/app-frontend/src/features/settings/app-settings-modal/index.vue', [
	['settings logo', '<ModrinthIcon aria-hidden="true" class="w-6 h-6" />', '<NoAdsMark />', true],
	[
		'ad-free tag next to the version',
		'<p class="m-0">\\n\\s*\\{\\{ formatMessage\\(messages\\.appVersion, \\{ version: appInfo\\.version \\}\\) \\}\\}\\n\\s*</p>',
		'<p class="m-0 flex items-center gap-1.5 whitespace-nowrap">\n{{ formatMessage(messages.appVersion, { version: appInfo.version }) }}\n<span class="rounded-full bg-brand-highlight px-1.5 py-0.5 text-[10px] font-bold leading-none text-brand">Ad-free</span>\n</p>',
		true,
	],
	['settings logo import', '(?<=^<script setup lang="ts">\\n)', "import NoAdsMark from '@/components/no-ads/NoAdsMark.vue'\n", true],
])
editJson('apps/app/capabilities/core.json', (c) => c.permissions.push('core:window:allow-set-title'))

// 5. Installer: offer to replace the official app. See replace-official.nsh.
for (const file of ['replace-official.nsh', 'copy-logo.ps1', 'name-shortcut.ps1']) copyFileSync(join(here, file), join(root, 'apps/app/nsis', file))
edit('apps/app/nsis/hooks.nsi', [
	['offer to replace the official app', '^!macro NSIS_HOOK_PREINSTALL$', '!include "${__FILEDIR__}\\replace-official.nsh"\n\n!macro NSIS_HOOK_PREINSTALL\n    !insertmacro NOADS_REPLACE_OFFICIAL', true],
	['keep the chosen shortcut name', '^!macro NSIS_HOOK_POSTINSTALL$', '!macro NSIS_HOOK_POSTINSTALL\n    !insertmacro NOADS_POSTINSTALL', true],
])
const hooks = join(root, 'apps/app/nsis/hooks.nsi')
if (!readFileSync(hooks, 'utf8').includes('NSIS_HOOK_PREUNINSTALL')) {
	appendFileSync(hooks, '\n!macro NSIS_HOOK_PREUNINSTALL\n    !insertmacro NOADS_PREUNINSTALL\n!macroend\n')
}

// 6. Version number, same as the official release.
for (const file of ['apps/app/Cargo.toml', 'packages/app-lib/Cargo.toml']) {
	edit(file, [['version', '^version = "[^"]+"$', `version = "${version}"`]])
}
editJson('apps/app-frontend/package.json', (p) => (p.version = version))
