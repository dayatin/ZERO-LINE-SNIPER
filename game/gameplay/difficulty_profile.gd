class_name DifficultyProfile
extends RefCounted

## Difficulty Preset Tiers for Campaign Operations & Tactical Contracts (Subphase 21.2).
## Controls wind turbulence scaling, enemy visual/acoustic acuity, AI return-fire damage,
## tactical HUD assist visibility, and XP reward multipliers.

enum Tier {
	MARKSMAN = 0,
	VETERAN = 1,
	REALISM = 2,
}

const SPECS := {
	Tier.MARKSMAN: {
		"id": "marksman",
		"label": "Marksman (Assisted)",
		"wind_scale": 0.65,
		"ai_acuity": 0.78,
		"ai_damage_scale": 0.75,
		"hud_assists": true,
		"xp_multiplier": 0.85,
		"desc": "Reduced wind drift & slower enemy detection. Full HUD aids.",
	},
	Tier.VETERAN: {
		"id": "veteran",
		"label": "Veteran (Standard)",
		"wind_scale": 1.00,
		"ai_acuity": 1.00,
		"ai_damage_scale": 1.00,
		"hud_assists": true,
		"xp_multiplier": 1.00,
		"desc": "Authentic ballistic wind, patrol acuity, and standard XP rewards.",
	},
	Tier.REALISM: {
		"id": "realism",
		"label": "Zero Line Realism (+50% XP)",
		"wind_scale": 1.35,
		"ai_acuity": 1.30,
		"ai_damage_scale": 1.45,
		"hud_assists": false,
		"xp_multiplier": 1.50,
		"desc": "Strong crosswinds, sharper enemy patrols, HUD wind/blips hidden (+50% XP).",
	},
}


static func get_spec(tier: int) -> Dictionary:
	var clamped: int = clampi(tier, Tier.MARKSMAN, Tier.REALISM)
	return (SPECS.get(clamped, SPECS[Tier.VETERAN]) as Dictionary).duplicate(true)


static func id_to_tier(id_str: String) -> int:
	match id_str.strip_edges().to_lower():
		"marksman":
			return Tier.MARKSMAN
		"realism", "zero_line_realism":
			return Tier.REALISM
		_:
			return Tier.VETERAN
