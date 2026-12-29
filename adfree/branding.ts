// Finds the logo files in this PC's branding folder, if there are any.
//   local-look.ps1  -> logo-dark.svg, logo-light.svg, mark.svg, taskbar.png
//   the installer   -> icon.png, if the person says yes when it asks
// None of them ship with the build.
import { convertFileSrc } from '@tauri-apps/api/core'
import { Image as TauriImage } from '@tauri-apps/api/image'
import { appDataDir, join } from '@tauri-apps/api/path'
import { getCurrentWindow } from '@tauri-apps/api/window'
import { ref } from 'vue'

export const branding = ref<{ dark?: string; light?: string; mark?: string; icon?: string; taskbar?: string }>({})

function find(dir: string, name: string) {
	return join(dir, name).then(
		(path) =>
			new Promise<string | undefined>((resolve) => {
				const src = convertFileSrc(path)
				const image = new Image()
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
			const [dark, light, mark, icon, taskbar] = await Promise.all(
				['logo-dark.svg', 'logo-light.svg', 'mark.svg', 'icon.png', 'taskbar.png'].map((name) =>
					find(dir, name),
				),
			)
			branding.value = { dark, light, mark, icon, taskbar }
		} catch {
			// No branding folder: keep the built-in look.
		}
	})()
	return loading
}

// Uses taskbar.png as the window's icon while the app is running.
export async function setTaskbarIcon(src: string) {
	const size = 64
	const image = new Image()
	image.crossOrigin = 'anonymous'
	image.src = src
	await image.decode()
	const canvas = document.createElement('canvas')
	canvas.width = canvas.height = size
	const context = canvas.getContext('2d')
	if (!context) return
	context.imageSmoothingQuality = 'high'
	context.drawImage(image, 0, 0, size, size)
	const pixels = new Uint8Array(context.getImageData(0, 0, size, size).data)
	await getCurrentWindow().setIcon(await TauriImage.new(pixels, size, size))
}
