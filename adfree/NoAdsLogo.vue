<script setup lang="ts">
// Title bar logo. The published build shows its own name. If this PC has a
// branding folder (see branding.ts), that logo is shown with a small "No ads".
import { TextLogo } from '@modrinth/ui'
import { getCurrentWindow } from '@tauri-apps/api/window'
import { computed, onMounted } from 'vue'

import { branding, loadBranding, setTaskbarIcon } from './branding'

const icon = computed(() => branding.value.icon ?? branding.value.mark)

onMounted(async () => {
	await loadBranding()
	if (branding.value.dark || icon.value) {
		getCurrentWindow()
			.setTitle('Modrinth App (no ads)')
			.catch(() => {})
	}
	if (branding.value.taskbar) setTaskbarIcon(branding.value.taskbar).catch(console.error)
})
</script>

<template>
	<div v-if="branding.dark && branding.light" class="pointer-events-none flex shrink-0 flex-col">
		<img
			:src="branding.dark"
			alt="Modrinth"
			class="h-[22px] w-auto self-start [.light-mode_&]:hidden [.light_&]:hidden"
		/>
		<img
			:src="branding.light"
			alt="Modrinth"
			class="hidden h-[22px] w-auto self-start [.light-mode_&]:block [.light_&]:block"
		/>
		<span class="pl-[27px] text-[9px] font-semibold leading-[10px] tracking-wide text-secondary">
			No ads
		</span>
	</div>
	<div v-else-if="icon" class="pointer-events-none flex shrink-0 items-center gap-2">
		<img :src="icon" alt="" class="size-7" />
		<div class="flex flex-col">
			<span class="text-lg font-bold leading-5 text-contrast">Modrinth</span>
			<span class="text-[9px] font-semibold leading-[10px] tracking-wide text-secondary">No ads</span>
		</div>
	</div>
	<TextLogo v-else class="pointer-events-none h-7 w-auto shrink-0 text-contrast" />
</template>
