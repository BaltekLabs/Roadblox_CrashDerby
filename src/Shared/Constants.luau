local Constants = {
	ROUND = {
		COUNTDOWN_TIME = 8,
		ROUND_TIME = 180,
		INTERMISSION_TIME = 12,
		MIN_PLAYERS = 1,
	},
	CURRENCY = {
		STARTING_BALANCE = 500,
		DAMAGE_DEALT_RATE = 0.5, -- currency earned per point of damage dealt to others
		SURVIVAL_BONUS = 250,
		WIN_BONUS = 750,
	},
	DAMAGE = {
		MIN_IMPACT_SPEED = 12, -- studs/sec of relative closing speed before a hit counts
		IMPACT_DAMAGE_SCALE = 0.9,
		PART_DETACH_THRESHOLD = 55, -- single-hit damage needed to blow a panel off
		WRECK_SMOKE_HEALTH_PCT = 0.35,
		HIT_COOLDOWN = 0.15, -- seconds before the same pair of parts can damage each other again
	},
}

return Constants
