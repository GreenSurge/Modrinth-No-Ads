<script setup lang="ts">
withDefaults(defineProps<{ animate?: boolean }>(), { animate: false })
</script>

<template>
	<svg viewBox="0 0 330 56" xmlns="http://www.w3.org/2000/svg" role="img" aria-label="No-Ads Launcher">
		<g transform="translate(0 2) scale(0.1)" fill="var(--color-brand)">
			<path d="M256 48 436 152 256 256 76 152Z" />
			<path d="M60 184 238 287V464L60 361Z" fill-opacity=".7" />
			<path d="M452 184 274 287V464L452 361Z" fill-opacity=".45" />
		</g>
		<text x="62" y="39" font-size="32" font-weight="700" fill="currentColor">No-Ads Launcher</text>
	</svg>
</template>
