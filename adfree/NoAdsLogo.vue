<script setup lang="ts">
// Title bar logo. The published build shows its own name. If this PC has a
// branding folder in the app's data folder (see local-look.ps1), that logo is
// shown instead, with a small "No ads" under it.
import { TextLogo } from '@modrinth/ui'
import { convertFileSrc } from '@tauri-apps/api/core'
import { appDataDir, join } from '@tauri-apps/api/path'
import { getCurrentWindow } from '@tauri-apps/api/window'
import { onMounted, ref } from 'vue'

const dark = ref<string>()
const light = ref<string>()
const loaded = ref(0)

onMounted(async () => {
	try {
		const dir = await join(await appDataDir(), 'branding')
		dark.value = convertFileSrc(await join(dir, 'logo-dark.svg'))
		light.value = convertFileSrc(await join(dir, 'logo-light.svg'))
	} catch {
		// Keep the built-in logo.
	}
})

function onLoad() {
	loaded.value++
	if (loaded.value === 2) {
		getCurrentWindow()
			.setTitle('Modrinth App (no ads)')
			.catch(() => {})
	}
}
</script>

<template>
	<div class="pointer-events-none flex shrink-0 flex-col justify-center">
		<template v-if="dark && light">
			<img
				v-show="loaded === 2"
				:src="dark"
				alt=""
				class="h-[22px] w-auto self-start [.light-mode_&]:!hidden [.light_&]:!hidden"
				@load="onLoad"
			/>
			<img
				v-show="loaded === 2"
				:src="light"
				alt=""
				class="hidden h-[22px] w-auto self-start [.light-mode_&]:block [.light_&]:block"
				@load="onLoad"
			/>
		</template>
		<TextLogo v-if="loaded < 2" class="h-[22px] w-auto self-start text-contrast" />
		<span
			class="text-[9px] font-semibold leading-[10px] tracking-wide text-secondary"
			:class="loaded === 2 ? 'pl-[27px]' : 'pl-[25px]'"
			>{{ loaded === 2 ? 'No ads' : 'Unofficial build' }}</span
		>
	</div>
</template>
