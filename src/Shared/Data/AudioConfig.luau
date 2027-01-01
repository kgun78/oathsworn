--!strict
-- Layer 1 (Data): Pure primitive configuration for audio cue keys (boss telegraphs, abilities, UI feedback).
-- Zero Roblox types or globals. Phase 0.1 scaffold (ROADMAP Slice 5.5): contract-only.
--
-- Accessibility rule (docs/GAME_OVERVIEW.md): important combat audio cues MUST always be paired with
-- visual ground/HUD indicators (shapes, icons, flash) so the game is playable with sound muted.
-- Never convey telegraphs by audio OR color alone — pair sound + shape/icon + color.

-- Canonical cue keys used by both the future Server audio emitter and Client Audio player.
-- Values are reserved string ids; Roblox asset ids land with the audio implementation slice (Slice 14).
export type CueKey = string

local AudioConfig = {
	-- Boss/enemy telegraph cues (always paired with ground indicators + HUD shapes).
	BossTelegraphKeys = {} :: { [string]: CueKey },

	-- Ability cast/hit feedback cues.
	AbilityCueKeys = {} :: { [string]: CueKey },

	-- UI feedback cues (panel open/close, quest complete, achievement unlock).
	UICueKeys = {} :: { [string]: CueKey },
}

return AudioConfig
