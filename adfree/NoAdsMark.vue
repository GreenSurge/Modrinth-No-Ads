<script setup lang="ts">
// Small logo at the bottom of Settings, next to the version number.
import { ModrinthIcon } from '@modrinth/assets'
import { computed, onMounted } from 'vue'

import { branding, loadBranding } from './branding'

const mark = computed(() => branding.value.mark ?? branding.value.icon)
onMounted(loadBranding)
</script>

<template>
	<img v-if="mark" :src="mark" alt="" class="block size-6" />
	<ModrinthIcon v-else aria-hidden="true" class="block size-6" />
</template>
