<script setup lang="ts">
import {
	BoxIcon,
	CompassIcon,
	HomeIcon,
	PlusIcon,
	SearchIcon,
	SettingsIcon,
	ShirtIcon,
	ImageIcon,
	PlayIcon,
} from '@modrinth/assets'
import { Avatar } from '@modrinth/ui'
import { computed, nextTick, onBeforeUnmount, onMounted, ref, watch } from 'vue'
import { useRouter } from 'vue-router'

import { getInstanceIconUrl, list as listInstances, run } from '@/helpers/instance'
import { get_all as getRunningProcesses } from '@/helpers/process'
type InstanceLike = {
	id: string
	name?: string
	icon_path?: string | null
	loader?: string
	game_version?: string
	last_played?: string | number | null
	created?: string | number | null
	install_stage?: string
}

type PaletteAction = {
	id: string
	kind: 'action' | 'instance'
	title: string
	subtitle?: string
	icon?: any
	iconSrc?: string | null
	iconTint?: string
	run: () => void | Promise<void>
	keywords?: string
}

const props = defineProps<{
	openSettings?: () => void
	openCreateInstance?: () => void
}>()

const router = useRouter()

const open = ref(false)
const query = ref('')
const selectedIndex = ref(0)
const inputRef = ref<HTMLInputElement | null>(null)
const listRef = ref<HTMLElement | null>(null)
const instances = ref<InstanceLike[]>([])
const runningIds = ref<Set<string>>(new Set())
const loading = ref(false)

function timeValue(value: unknown) {
	if (!value) return 0
	const t = new Date(value as any).getTime()
	return Number.isFinite(t) ? t : 0
}

function isEditableTarget(target: EventTarget | null) {
	const el = target as HTMLElement | null
	if (!el) return false
	const tag = el.tagName?.toLowerCase()
	if (tag === 'input' || tag === 'textarea' || tag === 'select') return true
	if (el.isContentEditable) return true
	return false
}

async function loadData() {
	loading.value = true
	try {
		const [all, running] = await Promise.all([
			listInstances().catch(() => [] as GameInstance[]),
			getRunningProcesses().catch(() => [] as any[]),
		])
		instances.value = [...(all ?? [])].sort((a, b) => {
			const aTime = timeValue(a.last_played ?? a.created)
			const bTime = timeValue(b.last_played ?? b.created)
			if (aTime !== bTime) return bTime - aTime
			return (a.name || '').localeCompare(b.name || '')
		})
		runningIds.value = new Set((running ?? []).map((p: any) => p.profile_path ?? p.instance_id ?? p.id ?? p))
	} finally {
		loading.value = false
	}
}

function close() {
	open.value = false
	query.value = ''
	selectedIndex.value = 0
}

async function openPalette() {
	open.value = true
	query.value = ''
	selectedIndex.value = 0
	await loadData()
	await nextTick()
	inputRef.value?.focus()
	inputRef.value?.select()
}

function toggle() {
	if (open.value) close()
	else void openPalette()
}

const staticActions = computed<PaletteAction[]>(() => {
	const actions: PaletteAction[] = [
		{
			id: 'home',
			kind: 'action',
			title: 'Go to Home',
			subtitle: 'Library overview',
			icon: HomeIcon,
			keywords: 'home library main',
			run: () => router.push('/'),
		},
		{
			id: 'browse-modpacks',
			kind: 'action',
			title: 'Browse modpacks',
			subtitle: 'Discover new modpacks',
			icon: CompassIcon,
			keywords: 'browse discover modpacks mods',
			run: () => router.push('/browse/modpack'),
		},
		{
			id: 'browse-mods',
			kind: 'action',
			title: 'Browse mods',
			subtitle: 'Find mods for your instances',
			icon: BoxIcon,
			keywords: 'browse discover mods',
			run: () => router.push('/browse/mod'),
		},
		{
			id: 'skins',
			kind: 'action',
			title: 'Skins',
			subtitle: 'Manage Minecraft skins',
			icon: ShirtIcon,
			keywords: 'skins cape appearance',
			run: () => router.push('/skins'),
		},
		{
			id: 'screenshots',
			kind: 'action',
			title: 'Screenshots',
			subtitle: 'View your screenshots',
			icon: ImageIcon,
			keywords: 'screenshots images gallery',
			run: () => router.push('/screenshots'),
		},
	]
	if (props.openCreateInstance) {
		actions.unshift({
			id: 'create-instance',
			kind: 'action',
			title: 'Create new instance',
			subtitle: 'Set up a new Minecraft instance',
			icon: PlusIcon,
			keywords: 'new create instance modpack',
			run: () => props.openCreateInstance?.(),
		})
	}
	if (props.openSettings) {
		actions.push({
			id: 'settings',
			kind: 'action',
			title: 'Open settings',
			subtitle: 'App preferences and account',
			icon: SettingsIcon,
			keywords: 'settings preferences options',
			run: () => props.openSettings?.(),
		})
	}
	return actions
})

function instanceSubtitle(instance: InstanceLike) {
	const bits: string[] = []
	if (instance.loader) bits.push(String(instance.loader))
	if (instance.game_version) bits.push(String(instance.game_version))
	if (runningIds.value.has(instance.id)) bits.push('Running')
	return bits.join(' · ') || 'Instance'
}

const instanceActions = computed<PaletteAction[]>(() =>
	instances.value.map((instance) => ({
		id: `instance:${instance.id}`,
		kind: 'instance' as const,
		title: instance.name || 'Unnamed instance',
		subtitle: instanceSubtitle(instance),
		iconSrc: getInstanceIconUrl(instance.icon_path),
		iconTint: instance.id,
		keywords: `${instance.name ?? ''} ${instance.loader ?? ''} ${instance.game_version ?? ''}`,
		run: () => router.push(`/instance/${encodeURIComponent(instance.id)}`),
	})),
)

const filtered = computed<PaletteAction[]>(() => {
	const q = query.value.trim().toLowerCase()
	const all = [...staticActions.value, ...instanceActions.value]
	if (!q) {
		const recent = instanceActions.value.slice(0, 6)
		const rest = staticActions.value
		return [...recent, ...rest]
	}
	return all
		.map((item) => {
			const hay = `${item.title} ${item.subtitle ?? ''} ${item.keywords ?? ''}`.toLowerCase()
			let score = 0
			if (hay === q) score += 100
			if (item.title.toLowerCase().startsWith(q)) score += 40
			if (item.title.toLowerCase().includes(q)) score += 20
			if (hay.includes(q)) score += 10
			// simple subsequence bonus for short queries
			if (q.length > 1) {
				let i = 0
				for (const ch of hay) {
					if (ch === q[i]) i++
					if (i === q.length) {
						score += 5
						break
					}
				}
			}
			return { item, score }
		})
		.filter((x) => x.score > 0)
		.sort((a, b) => b.score - a.score || a.item.title.localeCompare(b.item.title))
		.slice(0, 14)
		.map((x) => x.item)
})

watch(filtered, (items) => {
	if (selectedIndex.value >= items.length) selectedIndex.value = Math.max(0, items.length - 1)
})

watch(query, () => {
	selectedIndex.value = 0
})

async function runItem(item: PaletteAction | undefined) {
	if (!item) return
	close()
	await item.run()
}

async function launchSelectedInstance() {
	const item = filtered.value[selectedIndex.value]
	if (!item || item.kind !== 'instance') return
	const id = item.id.slice('instance:'.length)
	close()
	try {
		await run(id)
	} catch (err) {
		// fall back to opening the instance page so the user sees the error context
		console.error('Failed to launch instance from command palette', err)
		await router.push(`/instance/${encodeURIComponent(id)}`)
	}
}

function onKeydown(e: KeyboardEvent) {
	const key = e.key.toLowerCase()
	const mod = e.metaKey || e.ctrlKey
	if (mod && key === 'k') {
		e.preventDefault()
		e.stopPropagation()
		toggle()
		return
	}
	if (!open.value) return

	if (key === 'escape') {
		e.preventDefault()
		close()
		return
	}
	if (key === 'arrowdown') {
		e.preventDefault()
		selectedIndex.value = Math.min(selectedIndex.value + 1, Math.max(0, filtered.value.length - 1))
		scrollSelectedIntoView()
		return
	}
	if (key === 'arrowup') {
		e.preventDefault()
		selectedIndex.value = Math.max(selectedIndex.value - 1, 0)
		scrollSelectedIntoView()
		return
	}
	if (key === 'enter') {
		e.preventDefault()
		// Ctrl/Cmd+Enter launches an instance directly
		if (mod) {
			void launchSelectedInstance()
		} else {
			void runItem(filtered.value[selectedIndex.value])
		}
	}
}

function scrollSelectedIntoView() {
	void nextTick(() => {
		const el = listRef.value?.querySelector<HTMLElement>(`[data-index="${selectedIndex.value}"]`)
		el?.scrollIntoView({ block: 'nearest' })
	})
}

function onGlobalKeydown(e: KeyboardEvent) {
	// Don't hijack when typing in inputs, unless it's the palette toggle
	const key = e.key.toLowerCase()
	const mod = e.metaKey || e.ctrlKey
	if (mod && key === 'k') {
		onKeydown(e)
		return
	}
	if (open.value) onKeydown(e)
}

onMounted(() => {
	window.addEventListener('keydown', onGlobalKeydown, { capture: true })
})
onBeforeUnmount(() => {
	window.removeEventListener('keydown', onGlobalKeydown, { capture: true } as any)
})

defineExpose({ open: openPalette, close, toggle })
</script>

<template>
	<Teleport to="body">
		<Transition name="cmdk-fade">
			<div
				v-if="open"
				class="fixed inset-0 z-[1000] flex items-start justify-center px-4 pt-[min(14vh,8rem)]"
				aria-modal="true"
				role="dialog"
				@click.self="close"
			>
				<div class="absolute inset-0 bg-black/55 backdrop-blur-[6px]" @click="close"></div>
				<div
					class="cmdk-panel relative z-10 w-full max-w-[42rem] overflow-hidden rounded-2xl border border-solid border-white/10 bg-bg-raised shadow-2xl"
				>
					<div class="flex items-center gap-3 border-0 border-b border-solid border-divider px-4 py-3">
						<SearchIcon class="h-5 w-5 shrink-0 text-secondary" />
						<input
							ref="inputRef"
							v-model="query"
							type="text"
							class="min-w-0 flex-1 border-none bg-transparent text-base text-contrast outline-none placeholder:text-secondary"
							placeholder="Search instances or actions..."
							autocomplete="off"
							spellcheck="false"
						/>
						<kbd
							class="hidden sm:inline-flex items-center rounded-md border border-solid border-white/10 bg-bg px-1.5 py-0.5 text-[11px] font-medium text-secondary"
						>
							Esc
						</kbd>
					</div>

					<div ref="listRef" class="max-h-[min(60vh,28rem)] overflow-y-auto p-2">
						<div
							v-if="!loading && filtered.length === 0"
							class="px-3 py-8 text-center text-sm text-secondary"
						>
							No results for “{{ query }}”.
						</div>

						<button
							v-for="(item, index) in filtered"
							:key="item.id"
							:data-index="index"
							type="button"
							class="cmdk-item flex w-full items-center gap-3 rounded-xl border-none px-3 py-2.5 text-left transition-colors"
							:class="
								index === selectedIndex
									? 'bg-button-bgActive text-contrast'
									: 'bg-transparent text-primary hover:bg-button-bg'
							"
							@mousemove="selectedIndex = index"
							@click="runItem(item)"
						>
							<div
								class="flex h-9 w-9 shrink-0 items-center justify-center rounded-[10px] bg-bg text-secondary"
								:class="index === selectedIndex ? 'bg-black/10' : ''"
							>
								<Avatar
									v-if="item.kind === 'instance'"
									:src="item.iconSrc ?? undefined"
									size="28px"
									:tint-by="item.iconTint"
								/>
								<component :is="item.icon" v-else class="h-5 w-5" />
							</div>
							<div class="min-w-0 flex-1">
								<div class="truncate text-sm font-medium text-contrast">{{ item.title }}</div>
								<div class="truncate text-xs text-secondary">{{ item.subtitle }}</div>
							</div>
							<div class="hidden shrink-0 items-center gap-2 sm:flex">
								<span
									v-if="item.kind === 'instance' && index === selectedIndex"
									class="text-[11px] text-secondary"
								>
									Ctrl+Enter to launch
								</span>
								<PlayIcon
									v-if="item.kind === 'instance' && index === selectedIndex"
									class="h-4 w-4 text-secondary"
								/>
							</div>
						</button>
					</div>

					<div
						class="flex items-center justify-between gap-3 border-0 border-t border-solid border-divider px-4 py-2 text-[11px] text-secondary"
					>
						<div class="flex items-center gap-3">
							<span><kbd class="cmdk-kbd">↑↓</kbd> navigate</span>
							<span><kbd class="cmdk-kbd">Enter</kbd> open</span>
							<span><kbd class="cmdk-kbd">Ctrl</kbd>+<kbd class="cmdk-kbd">Enter</kbd> launch</span>
						</div>
						<span class="hidden sm:inline">Command Center</span>
					</div>
				</div>
			</div>
		</Transition>
	</Teleport>
</template>

<style scoped>
.cmdk-fade-enter-active,
.cmdk-fade-leave-active {
	transition: opacity 0.14s ease;
}
.cmdk-fade-enter-active .cmdk-panel,
.cmdk-fade-leave-active .cmdk-panel {
	transition:
		transform 0.16s ease,
		opacity 0.16s ease;
}
.cmdk-fade-enter-from,
.cmdk-fade-leave-to {
	opacity: 0;
}
.cmdk-fade-enter-from .cmdk-panel,
.cmdk-fade-leave-to .cmdk-panel {
	transform: translateY(-8px) scale(0.98);
	opacity: 0;
}
.cmdk-kbd {
	font: inherit;
	font-size: 10px;
	padding: 0 0.3rem;
	border-radius: 0.3rem;
	border: 1px solid rgba(255, 255, 255, 0.1);
	background: rgba(255, 255, 255, 0.04);
	color: inherit;
}
.cmdk-item {
	cursor: pointer;
}
</style>
