--!strict
-- Layer 1 (Data): the shared look of every UI element: colors, fonts, text sizes, corner and
-- stroke metrics, and icon glyphs. Change the theme here; layouts live in the sibling configs.

local UiTheme = {
	Palette = {
		PanelBgRGB = { r = 18, g = 22, b = 30 },
		PanelBgTransparency = 0.22,
		PanelBgSolidTransparency = 0.12, -- Denser panel used behind the resource readouts
		BarTrackRGB = { r = 28, g = 32, b = 42 },
		BronzeBorderRGB = { r = 198, g = 152, b = 78 },
		BronzeTrimRGB = { r = 145, g = 108, b = 52 },
		VitalityFillRGB = { r = 64, g = 188, b = 96 },
		VitalityLowRGB = { r = 215, g = 62, b = 62 },
		TargetIconRGB = { r = 235, g = 95, b = 75 },
		TargetHealthFillRGB = { r = 198, g = 56, b = 52 },
		FervorFillRGB = { r = 238, g = 178, b = 48 },
		SurgeReadyRGB = { r = 48, g = 135, b = 225 },
		RallyReadyRGB = { r = 46, g = 128, b = 88 },
		ButtonIdleRGB = { r = 26, g = 32, b = 44 },
		ButtonDisabledRGB = { r = 20, g = 24, b = 32 },
		TextPrimaryRGB = { r = 245, g = 244, b = 238 },
		TextMutedRGB = { r = 175, g = 182, b = 196 },
	},

	-- Names of `Enum.Font` items; resolved to engine values by the client components.
	Fonts = { Heavy = "GothamBlack", Bold = "GothamBold" },

	TextSize = { Tiny = 8, Small = 10, Body = 11, ButtonLarge = 12, Icon = 16, Glyph = 20 },

	-- Readability outline transparency for text drawn over filled bars.
	TextOutline = { Soft = 0.35, Strong = 0.3 },

	CornerRadius = 4, -- Pixels, for rectangular bars and plates
	Stroke = { Thin = 1, Medium = 1.5, Bold = 2, Primary = 2.2, Portrait = 2.5 },

	-- Glyphs pair with color so cues never rely on color alone.
	Icons = { HeroPortrait = "⚡", Target = "🎯", SurgeHit = "⚡" },
}

return UiTheme
