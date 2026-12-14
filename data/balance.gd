extends RefCounted

# Approved ranges. No upgrade or save mutations in 6.0.
const LEVEL_MIN = 1
const LEVEL_MAX = 112
const PRESTIGE_MIN = 0
const PRESTIGE_MAX = 6
const ABILITY_MIN = 1
const ABILITY_MAX = 32
const PRESTIGE_MILESTONES = [3, 6]
const ABILITY_MILESTONES = [8, 16, 24, 32]
const MILESTONES = {25: 0.05, 50: 0.05, 75: 0.05, 100: 0.05, 112: 0.10}
const PRESTIGE_RATE = 0.12
const STATS = [
	"hp", "attack", "mag", "defense", "res", "speed", "crit", "cdmg", "acc", "eva", "ten", "agr"
]

# Provisional eligibility and tuning. Dictionary keys are internal stat names.
const ELIGIBLE = ["hp", "attack", "mag", "defense", "res", "speed"]
const DEFENSE_CURVE = {"threshold": 12.0, "ceiling": 24.0, "per_level": 0.01, "per_prestige": 0.12}
const SPEED_CURVE = {"threshold": 64.0, "ceiling": 100.0, "reference_hp": 250.0, "sensitivity": 0.5}
const DEFAULT_CAPS = {"crit": {"policy": "hard", "ceiling": 1.0}, "ten": {"policy": "none"}}
const NO_CAP = {"policy": "none"}
const RARITIES = {
	1: ["Common", 100, 1.00],
	2: ["Uncommon", 115, 1.30],
	3: ["Rare", 135, 1.70],
	4: ["Epic", 160, 2.30],
	5: ["Legendary", 185, 3.10],
	6: ["Unique", 215, 4.20]
}
const WEIGHTS = {
	"hp": 0.1,
	"attack": 1.0,
	"mag": 0.8,
	"defense": 2.0,
	"res": 2.0,
	"speed": 1.2,
	"crit": 100.0,
	"cdmg": 10.0,
	"acc": 15.0,
	"eva": 120.0,
	"ten": 50.0,
	"agr": 0.2
}
const BUDGET_TOLERANCE = 0.1
# Existing sandbox values.
const DEMO_GROWTH = {"hp": 5, "attack": 1}
const MIN_HP = 1
const MIN_SPEED = 0.01
const SHIELD_CAP_MULTIPLIER = 3.0
const INITIATIVE = 100.0
const ENERGY_GAIN = 20
const ENERGY_CAP = 100
const RULES = {"minimum": 1, "mitigation": 1.0, "accuracy_bonus": 0.0}
const MIN_EFFECT_TIME = 0.01
const TICK_INTERVAL = 1.0
const INITIATIVE_MARGIN = 0.001
const DEMO_CLIMAX_COST = 100
const DEMO_CLIMAX_COOLDOWN = 6
const DEMO_THRESHOLD = 0.35
