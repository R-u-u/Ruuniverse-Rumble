extends RefCounted

signal logged(message: String)
signal struck(at: float, source: Fighter, target: Fighter, amount: int, special: bool)

const THRESHOLD = 100.0
const ENERGY_GAIN = 20
const ENERGY_CAP = 100

class Fighter:
	var stats: Dictionary
	var side: int
	var hp: int
	var energy := 0
	var initiative := 0.0

	func _init(definition: Dictionary, team: int):
		stats = definition
		side = team
		hp = stats.hp

var units: Array[Fighter] = []
var winner := -1
var elapsed := 0.0
var paused := false
var rate := 1.0

func _init(parties: Array):
	for side in parties.size():
		for definition in parties[side]:
			units.append(Fighter.new(definition, side))

# Jump to each next attack so a long frame preserves event order.
func advance(delta: float) -> void:
	if paused:
		return
	var remaining := delta * rate
	while remaining > 0 and winner == -1:
		var step := remaining
		for unit in units:
			if unit.hp > 0:
				step = minf(step, (THRESHOLD - unit.initiative) / unit.stats.speed)
		elapsed += step
		remaining -= step
		for unit in units:
			if unit.hp > 0:
				unit.initiative += step * unit.stats.speed
		for unit in units:
			if unit.hp > 0 and unit.initiative >= THRESHOLD - 0.0000001:
				unit.initiative = 0
				unit.energy = mini(ENERGY_CAP, unit.energy + ENERGY_GAIN)
				_hit(unit, "Basic", 1.0)
				if winner != -1:
					return

func can_cast(unit: Fighter) -> bool:
	return (winner == -1 and not paused and unit.hp > 0
		and unit.stats.has("skill") and unit.energy >= unit.stats.skill.cost)

func cast(unit: Fighter) -> void:
	if can_cast(unit) and units.has(unit):
		var skill: Dictionary = unit.stats.skill
		unit.energy -= skill.cost
		_hit(unit, skill.title, skill.power, true)

func _hit(source: Fighter, action: String, power: float, special := false) -> void:
	for target in units:
		if target.side == source.side or target.hp == 0:
			continue
		var damage := maxi(1, roundi(source.stats.attack * power) - target.stats.defense)
		damage = mini(damage, target.hp)
		target.hp -= damage
		struck.emit(elapsed, source, target, damage, special)
		logged.emit("%s   %s   →   %s      −%d HP" % [
			source.stats.title, action, target.stats.title, damage])
		if target.hp == 0:
			target.initiative = 0
			logged.emit("%s defeated" % target.stats.title)
			for other in units:
				if other.side == target.side and other.hp > 0:
					return
			winner = source.side
			logged.emit("Victory" if winner == 0 else "Defeat")
		return
