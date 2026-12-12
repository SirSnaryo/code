<script setup lang="ts">
import { SpinnerIcon } from '@modrinth/assets'
import { Button, commonMessages, defineMessages, Input, useVIntl } from '@modrinth/ui'

import MemorySlider from '@/features/java/memory-slider.vue'
import { parseEnvVars, serializeEnvVars } from '@/helpers/settings'

import { useDefaultInstanceSettings } from '../use-default-instance-settings'
import JavaInstallations from './java-installations.vue'

const { formatMessage } = useVIntl()
const { settings, settingsQuery } = useDefaultInstanceSettings(
	(value) => ({
		memory: { ...value.memory },
		launchArgs: value.extra_launch_args.join(' '),
		envVars: serializeEnvVars(value.custom_env_vars),
	}),
	(value) => ({
		memory: { ...value.memory },
		extra_launch_args: value.launchArgs.trim().split(/\s+/).filter(Boolean),
		custom_env_vars: parseEnvVars(value.envVars),
	}),
)

const PERFORMANCE_JVM_ARGS =
	'-XX:+UnlockExperimentalVMOptions -XX:+UseG1GC -XX:G1NewSizePercent=20 -XX:G1ReservePercent=20 -XX:MaxGCPauseMillis=50 -XX:G1HeapRegionSize=32M -XX:+DisableExplicitGC -XX:+ParallelRefProcEnabled -XX:+AlwaysPreTouch -XX:+PerfDisableSharedMem'

const messages = defineMessages({
	javaInstallationsTitle: {
		id: 'app.settings.tabs.java-installations',
		defaultMessage: 'Java installations',
	},
	memoryAllocationTitle: {
		id: 'app.settings.default-instance-options.memory-allocation.title',
		defaultMessage: 'Memory allocation',
	},
	memoryAllocationDescription: {
		id: 'app.settings.default-instance-options.memory-allocation.description',
		defaultMessage: 'Maximum memory available to each instance.',
	},
	javaArgumentsTitle: {
		id: 'app.settings.default-instance-options.java-arguments.title',
		defaultMessage: 'Java arguments',
	},
	javaArgumentsPlaceholder: {
		id: 'app.settings.default-instance-options.java-arguments.placeholder',
		defaultMessage: 'Enter Java arguments...',
	},
	javaArgumentsDescription: {
		id: 'app.settings.default-instance-options.java-arguments.description',
		defaultMessage: 'Arguments passed to Java when launching an instance.',
	},
	performancePresetTitle: {
		id: 'app.settings.default-instance-options.performance-preset.title',
		defaultMessage: 'Performance mode (launcher-side)',
	},
	performancePresetDescription: {
		id: 'app.settings.default-instance-options.performance-preset.description',
		defaultMessage:
			'Applies a strong, safe G1GC JVM argument preset for smoother Minecraft performance. No mods installed. You can clear it anytime.',
	},
	performancePresetApply: {
		id: 'app.settings.default-instance-options.performance-preset.apply',
		defaultMessage: 'Apply performance preset',
	},
	performancePresetClear: {
		id: 'app.settings.default-instance-options.performance-preset.clear',
		defaultMessage: 'Clear preset',
	},
	performancePresetActive: {
		id: 'app.settings.default-instance-options.performance-preset.active',
		defaultMessage: 'Performance preset is active.',
	},
	environmentVariablesTitle: {
		id: 'app.settings.default-instance-options.environment-variables.title',
		defaultMessage: 'Environment variables',
	},
	environmentVariablesPlaceholder: {
		id: 'app.settings.default-instance-options.environment-variables.placeholder',
		defaultMessage: 'Enter environment variables...',
	},
	environmentVariablesDescription: {
		id: 'app.settings.default-instance-options.environment-variables.description',
		defaultMessage: 'Environment variables set when launching an instance.',
	},
})

function applyPerformancePreset() {
	if (!settings.value) return
	settings.value.launchArgs = PERFORMANCE_JVM_ARGS
}

function clearPerformancePreset() {
	if (!settings.value) return
	settings.value.launchArgs = ''
}
</script>

<template>
	<div class="flex flex-col gap-6">
		<section class="flex flex-col gap-4">
			<h2 class="m-0 text-xl font-semibold text-contrast">
				{{ formatMessage(messages.javaInstallationsTitle) }}
			</h2>
			<JavaInstallations />
		</section>
		<div class="flex flex-col gap-6 border-0 border-t border-solid border-surface-5 pt-6">
			<template v-if="settings">
				<div class="flex flex-col gap-2.5">
					<h2 class="m-0 text-lg font-semibold text-contrast">
						{{ formatMessage(messages.memoryAllocationTitle) }}
					</h2>
					<MemorySlider
						id="max-memory"
						v-model="settings.memory.maximum"
						:aria-label="formatMessage(messages.memoryAllocationTitle)"
					/>
					<p class="m-0 mt-1 leading-tight">
						{{ formatMessage(messages.memoryAllocationDescription) }}
					</p>
				</div>
				<div class="flex flex-col gap-2.5">
					<h2 class="m-0 text-lg font-semibold text-contrast">
						{{ formatMessage(messages.javaArgumentsTitle) }}
					</h2>
					<Input
						id="java-args"
						v-model="settings.launchArgs"
						:aria-label="formatMessage(messages.javaArgumentsTitle)"
						autocomplete="off"
						type="text"
						:placeholder="formatMessage(messages.javaArgumentsPlaceholder)"
						wrapper-class="w-full"
					/>
					<p class="m-0 leading-tight">
						{{ formatMessage(messages.javaArgumentsDescription) }}
					</p>
					<div class="mt-2 flex flex-col gap-2 rounded-xl border border-solid border-surface-5 bg-surface-2 p-3">
						<div class="flex flex-wrap items-center justify-between gap-2">
							<div class="flex flex-col gap-1">
								<span class="font-medium text-contrast">{{ formatMessage(messages.performancePresetTitle) }}</span>
								<span class="text-sm text-secondary">{{ formatMessage(messages.performancePresetDescription) }}</span>
							</div>
							<div class="flex items-center gap-2">
								<Button
									v-if="settings.launchArgs !== PERFORMANCE_JVM_ARGS"
									color="green"
									@click="applyPerformancePreset"
								>
									{{ formatMessage(messages.performancePresetApply) }}
								</Button>
								<Button v-else @click="clearPerformancePreset">
									{{ formatMessage(messages.performancePresetClear) }}
								</Button>
							</div>
						</div>
						<p
							v-if="settings.launchArgs === PERFORMANCE_JVM_ARGS"
							class="m-0 text-sm text-brand"
						>
							{{ formatMessage(messages.performancePresetActive) }}
						</p>
					</div>
				</div>
				<div class="flex flex-col gap-2.5">
					<h2 class="m-0 text-lg font-semibold text-contrast">
						{{ formatMessage(messages.environmentVariablesTitle) }}
					</h2>
					<Input
						id="env-vars"
						v-model="settings.envVars"
						:aria-label="formatMessage(messages.environmentVariablesTitle)"
						autocomplete="off"
						type="text"
						:placeholder="formatMessage(messages.environmentVariablesPlaceholder)"
						wrapper-class="w-full"
					/>
					<p class="m-0 leading-tight">
						{{ formatMessage(messages.environmentVariablesDescription) }}
					</p>
				</div>
			</template>
			<Button v-else-if="settingsQuery.isError.value" @click="settingsQuery.refetch()">
				{{ formatMessage(commonMessages.refreshButton) }}
			</Button>
			<div v-else class="flex items-center gap-2 text-secondary">
				<SpinnerIcon class="size-5 animate-spin" aria-hidden="true" />
				{{ formatMessage(commonMessages.loadingLabel) }}
			</div>
		</div>
	</div>
</template>
