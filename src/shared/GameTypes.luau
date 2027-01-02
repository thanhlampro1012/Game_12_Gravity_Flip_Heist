--!strict
-- Kiểu dữ liệu dùng chung cho client và server

export type LangCode = "en" | "vi"
export type TeamRole = "THIEF" | "GUARD"
export type HeistPhase = "INTERMISSION" | "INFILTRATE" | "ESCAPE" | "ROUND_SUMMARY"
export type GravityDir = "DOWN" | "UP"
export type ContextAction = "NONE" | "HACK" | "GRAB" | "RESCUE" | "CAPTURE" | "DECOY" | "INTERACT"

export type TerminalState = {
	index: number,
	label: string,
	onCeiling: boolean,
	progress: number,
	hacked: boolean,
}

export type SpectateTarget = {
	userId: number,
	name: string,
}

export type MapOptionInfo = {
	id: string,
	nameEn: string,
	nameVi: string,
	votes: number,
}

export type TutorialState = {
	completed: boolean,
	didFlip: boolean,
	didHack: boolean,
	didFinishObjective: boolean,
}

export type RoundSummary = {
	winnerRole: TeamRole,
	reasonKey: string,
	durationSec: number,
	mvpName: string,
	mvpStatKey: string,
	mvpValue: number,
	myReward: number,
}

export type PlayerSnapshot = {
	coins: number,
	persistent: boolean,
	loaded: boolean,
	role: TeamRole,
	gravityDir: GravityDir,
	flipCooldown: number,
	captured: boolean,
	eliminated: boolean,
	spectating: boolean,
	captureTimer: number,
	captureMax: number,
	rescueProgress: number,
	immuneTimer: number,
	captureCooldown: number,
	contextAction: ContextAction,
	guardChancePct: number,
	carryingRelic: boolean,
	anyCaptured: boolean,
	stormCooldown: number,
	pendingRole: TeamRole?,
	myMapVote: string?,
	tutorial: TutorialState,
	ownedPasses: { [string]: boolean },
	ownedSkins: { [string]: boolean },
	equippedSkin: string,
	achievements: { [string]: boolean },
	dailyStreak: number,
	dailyClaimedToday: boolean,
	dailyQuestLabelKey: string,
	heistWins: number,
	guardCaptures: number,
	upgrades: { [string]: number },
	dailyQuestProgress: number,
	dailyQuestGoal: number,
	dailyQuestClaimed: boolean,
	graphicsQuality: number,
}

export type StatePayload = {
	phase: HeistPhase,
	phaseTimer: number,
	roundNumber: number,
	activeMapId: string,
	activeMapNameEn: string,
	activeMapNameVi: string,
	mapVotingOpen: boolean,
	mapOptions: { MapOptionInfo },
	hackedCount: number,
	hackedNeeded: number,
	aliveThiefCount: number,
	capturedThiefCount: number,
	gravityStormActive: boolean,
	stormTimer: number,
	relicExtracted: boolean,
	terminals: { TerminalState },
	spectateTargets: { SpectateTarget },
	roundSummary: RoundSummary?,
	playerData: PlayerSnapshot,
	bannerEn: string,
	bannerVi: string,
}

return {}
