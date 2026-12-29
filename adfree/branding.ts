// Finds the logo files in this PC's branding folder, if there are any.
//   local-look.ps1  -> logo-dark.svg, logo-light.svg, mark.svg
//   the installer   -> icon.png, if the person says yes when it asks
// None of them ship with the build.
import { convertFileSrc } from '@tauri-apps/api/core'
import { appDataDir, join } from '@tauri-apps/api/path'
import { ref } from 'vue'

export const branding = ref<{ dark?: string; light?: string; mark?: string; icon?: string }>({})

function find(dir: string, name: string) {
	return join(dir, name).then(
		(path) =>
			new Promise<string | undefined>((resolve) => {
				const src = convertFileSrc(path)
				const image = new Image()
				image.crossOrigin = 'anonymous'
				image.onload = () => resolve(src)
				image.onerror = () => resolve(undefined)
				image.src = src
			}),
	)
}

let loading: Promise<void> | undefined

export function loadBranding() {
	loading ??= (async () => {
		try {
			const dir = await join(await appDataDir(), 'branding')
			const [dark, light, mark, icon] = await Promise.all(
				['logo-dark.svg', 'logo-light.svg', 'mark.svg', 'icon.png'].map((name) => find(dir, name)),
			)
			branding.value = { dark, light, mark, icon }
		} catch {
			// No branding folder: keep the built-in look.
		}
	})()
	return loading
}
