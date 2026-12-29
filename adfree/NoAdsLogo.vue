<script setup lang="ts">
// Title bar logo. The published build shows its own name. If this PC has a
// branding folder in the app's data folder, that logo is shown instead with a
// small "No ads" under it. Two things can create that folder:
//   local-look.ps1  -> logo-dark.svg and logo-light.svg
//   the installer   -> icon.png, if the person says yes when it asks
import { TextLogo } from '@modrinth/ui'
import { convertFileSrc } from '@tauri-apps/api/core'
import { appDataDir, join } from '@tauri-apps/api/path'
import { getCurrentWindow } from '@tauri-apps/api/window'
import { onMounted, ref } from 'vue'

const look = ref<'built-in' | 'logo' | 'icon'>('built-in')
const dark = ref('')
const light = ref('')
const icon = ref('')

function canLoad(src: string) {
	return new Promise<boolean>((resolve) => {
		const image = new Image()
		image.onload = () => resolve(true)
		image.onerror = () => resolve(false)
		image.src = src
	})
}

onMounted(async () => {
	try {
		const dir = await join(await appDataDir(), 'branding')
		dark.value = convertFileSrc(await join(dir, 'logo-dark.svg'))
		light.value = convertFileSrc(await join(dir, 'logo-light.svg'))
		icon.value = convertFileSrc(await join(dir, 'icon.png'))
		if ((await canLoad(dark.value)) && (await canLoad(light.value))) look.value = 'logo'
		else if (await canLoad(icon.value)) look.value = 'icon'
		if (look.value !== 'built-in') await getCurrentWindow().setTitle('Modrinth App (no ads)')
	} catch {
		// Keep whatever is showing.
	}
})
</script>

<template>
	<TextLogo
		v-if="look === 'built-in'"
		class="pointer-events-none h-7 w-auto shrink-0 text-contrast"
	/>
	<div v-else-if="look === 'logo'" class="pointer-events-none flex shrink-0 flex-col">
		<img
			:src="dark"
			alt="Modrinth"
			class="h-[22px] w-auto self-start [.light-mode_&]:hidden [.light_&]:hidden"
		/>
		<img
			:src="light"
			alt="Modrinth"
			class="hidden h-[22px] w-auto self-start [.light-mode_&]:block [.light_&]:block"
		/>
		<span class="pl-[27px] text-[9px] font-semibold leading-[10px] tracking-wide text-secondary">
			No ads
		</span>
	</div>
	<div v-else class="pointer-events-none flex shrink-0 items-center gap-2">
		<img :src="icon" alt="" class="size-7" />
		<div class="flex flex-col">
			<span class="text-lg font-bold leading-5 text-contrast">Modrinth</span>
			<span class="text-[9px] font-semibold leading-[10px] tracking-wide text-secondary">No ads</span>
		</div>
	</div>
</template>
