extends RefCounted

const Schema = preload("res://player/schema.gd")
const Files = preload("res://player/files.gd")
const Owned = preload("res://data/owned.gd")
var files: Files
var _data: Dictionary
var _since: int
var message := ""


func _init(directory := "user://"):
	files = Files.new(directory)
	reload()


func reload() -> bool:
	var loaded := files.load_profile()
	message = files.diagnostic
	if loaded.is_empty():
		if _data.is_empty():
			_data = Schema.starter()
		return false
	if _data.get("profile_id") == loaded.profile_id:
		loaded.playtime_ms = maxi(loaded.playtime_ms, playtime())
	_data = loaded
	_since = Time.get_ticks_msec()
	return true


func playtime() -> int:
	return _data.playtime_ms + Time.get_ticks_msec() - _since


func snapshot() -> Dictionary:
	var copy := _data.duplicate(true)
	copy.playtime_ms = playtime()
	return copy


func _commit(candidate: Dictionary) -> bool:
	var now := Time.get_ticks_msec()
	candidate.playtime_ms = _data.playtime_ms + now - _since
	if not Schema.validate(candidate):
		message = "Invalid values or references. No change."
		return false
	if not files.write(candidate):
		message = files.diagnostic
		return false
	_data = candidate
	_since = now
	message = "Saved."
	return true


func save() -> bool:
	return _commit(snapshot())


func reset_confirmed() -> bool:
	for file in [files.path, files.backup]:
		if FileAccess.file_exists(file) and not files.archive(file):
			message = "Could not preserve old data. Reset cancelled."
			return false
	var next := Schema.starter()
	files.expected = files.fingerprint()
	files.locked = false
	if not files.write(next, false):
		files.locked = true
		message = files.diagnostic
		return false
	_data = next
	_since = Time.get_ticks_msec()
	message = "Reset complete. Old files archived."
	if not files.replace(files.backup, FileAccess.get_file_as_string(files.path)):
		message += " Backup refresh failed."
	return true


func rename_player(value: String) -> bool:
	var p := snapshot()
	p.display_name = value.strip_edges()
	return _commit(p)


func set_party(ids: Array) -> bool:
	var p := snapshot()
	p.party = ids.duplicate(true)
	return _commit(p)


func owned_copy(key: String, position := -1) -> Owned:
	var record: Dictionary = _data.heroes[key]
	var definition: Dictionary = Schema.catalog()[record.definition]
	if position >= 0:
		definition = definition.duplicate()
		definition.title = "A%d" % (position + 1)
		definition.make_read_only()
	var owned := Owned.new(definition)
	owned.instance_id = key
	owned.level = record.level
	owned.prestige = record.prestige
	owned.ability_levels = record.ability_levels.duplicate()
	owned.equipment = record.equipment.duplicate()
	for ref in owned.equipment.values():
		owned.items[ref] = unique_item(ref)
	owned.skin = record.skin
	return owned


func combat_party() -> Array:
	var result := []
	for key in _data.party:
		result.append(owned_copy(key, result.size()))
	return result


func balance(key: String) -> int:
	return _data.currencies.get(key, 0)


func affordable(key: String, amount) -> bool:
	return amount is int and amount > 0 and amount <= balance(key)


func credit(key: String, amount) -> bool:
	if (
		not key in Schema.MONEY
		or not amount is int
		or amount <= 0
		or amount > Schema.LIMIT - balance(key)
	):
		message = "Invalid credit."
		return false
	var p := snapshot()
	p.currencies[key] += amount
	return _commit(p)


func debit(key: String, amount) -> bool:
	if not affordable(key, amount):
		message = "Invalid amount or insufficient balance."
		return false
	var p := snapshot()
	p.currencies[key] -= amount
	return _commit(p)


func count_stack(key: String) -> int:
	return _data.inventory.stacks.get(key, 0)


func add_stack(key: String, amount) -> bool:
	if not amount is int or amount <= 0 or amount > Schema.LIMIT - count_stack(key):
		message = "Invalid stack amount."
		return false
	var p := snapshot()
	p.inventory.stacks[key] = count_stack(key) + amount
	return _commit(p)


func remove_stack(key: String, amount) -> bool:
	if not amount is int or amount <= 0 or amount > count_stack(key):
		message = "Not enough items."
		return false
	var p := snapshot()
	p.inventory.stacks[key] -= amount
	if p.inventory.stacks[key] == 0:
		p.inventory.stacks.erase(key)
	return _commit(p)


func unique_item(id: String) -> Dictionary:
	return _data.inventory.unique.get(id, {}).duplicate(true)


func unique_ids(item := "") -> Array:
	var records: Dictionary = _data.inventory.unique
	return records.keys().filter(func(id): return item == "" or records[id].item == item)


func add_unique(item: String, level := 1, upgrade := 0, attributes := {}) -> String:
	var p := snapshot()
	var id := Schema.uid()
	p.inventory.unique[id] = {
		"item": item, "level": level, "upgrade": upgrade, "attributes": attributes.duplicate(true)
	}
	return id if _commit(p) else ""


func remove_unique(id: String) -> bool:
	var p := snapshot()
	if not p.inventory.unique.erase(id):
		message = "Unknown item."
		return false
	return _commit(p)


const Upgrades = preload("res://player/upgrades.gd")
const Economy = preload("res://data/economy.gd")


func upgrade(id: String, track: String, target) -> bool:
	var p = snapshot()
	var q = Upgrades.quote(p, id, track, target)
	if q.error:
		message = q.error
		return false
	_spend(p, q)
	p.heroes[id] = q.projected
	return _commit(p)


func _spend(p, q):
	p.currencies.Drachma -= q.cost
	for key in q.items:
		p.inventory.stacks[key] -= q.items[key]
		if p.inventory.stacks[key] == 0:
			p.inventory.stacks.erase(key)


func grant_test_resources() -> bool:
	var p = snapshot()
	p.currencies.Drachma = maxi(p.currencies.Drachma, Economy.TEST_FUNDS)
	for id in Economy.materials():
		p.inventory.stacks[id] = maxi(p.inventory.stacks.get(id, 0), Economy.TEST_STACK)
	return _commit(p)


# Acquisition boundary for future callers. One unlocked instance per definition
# from this operation. Historical records are never collapsed or discarded.
func acquire(definition: String) -> bool:
	if not Schema.catalog().has(definition):
		message = "Unknown hero."
		return false
	var p = snapshot()
	var locked = ""
	for id in p.heroes:
		var row = p.heroes[id]
		if row.definition == definition:
			if row.unlocked:
				return add_stack(Economy.copy_id(definition), 1)
			locked = id
	if locked:
		p.heroes[locked].unlocked = true
	else:
		var starter = Schema.starter().heroes["starter-" + definition]
		starter.source = "acquisition"
		p.heroes[Schema.uid()] = starter
	return _commit(p)


func dev_set_progression(id: String, level: int, prestige: int, levels: Dictionary) -> bool:
	var p = snapshot()
	var valid = p.heroes.has(id) and p.heroes[id].unlocked
	valid = valid and level >= Economy.Config.LEVEL_MIN and level <= Economy.Config.LEVEL_MAX
	valid = (
		valid
		and prestige >= Economy.Config.PRESTIGE_MIN
		and prestige <= Economy.Config.PRESTIGE_MAX
	)
	valid = valid and levels.size() == Schema.SLOTS.size()
	for slot in Schema.SLOTS:
		valid = (
			valid
			and levels.get(slot) is int
			and levels[slot] >= Economy.Config.ABILITY_MIN
			and levels[slot] <= Economy.Config.ABILITY_MAX
		)
	if not valid:
		message = "Invalid hero or progression range."
		return false
	p.heroes[id].level = level
	p.heroes[id].prestige = prestige
	p.heroes[id].ability_levels = levels.duplicate()
	return _commit(p)


func dev_clear_resources() -> bool:
	var p = snapshot()
	p.currencies.Drachma = 0
	for id in Economy.materials():
		p.inventory.stacks.erase(id)
	return _commit(p)


# One developer fixture grant, committed atomically with existing profile protections.
func grant_equipment_samples() -> bool:
	var gear = Schema.Gear
	var generator = preload("res://player/equipment_generator.gd").new(gear.SAMPLE_SEED)
	var candidate = snapshot()
	var items = candidate.inventory.unique
	for key in gear.definitions.keys() + [gear.SAMPLE_REPEAT]:
		var generated = generator.generate(key)
		if generated.is_empty() or items.has(generated.id):
			message = "Equipment generation failed. No items added."
			return false
		items[generated.id] = generated.record
	return _commit(candidate)


const GearActions = preload("res://player/gear_actions.gd")


func assign_gear(hero_id: String, slot: String, id: String, confirmed_owner := "") -> bool:
	var p = snapshot()
	var q = GearActions.assignment(p, hero_id, slot, id)
	if q.error or q.owner != confirmed_owner:
		message = q.error if q.error else "Confirm the current owner before transferring."
		return false
	if q.owner:
		p.heroes[q.owner].equipment.erase(slot)
	p.heroes[hero_id] = q.projected
	return _commit(p)


func upgrade_gear(id: String, target) -> bool:
	var p = snapshot()
	var q = GearActions.quote(p, id, target)
	if q.error:
		message = q.error
		return false
	_spend(p, q)
	p.inventory.unique[id] = q.projected
	return _commit(p)


func dev_gear_level(id: String, target: int) -> bool:
	var p = snapshot()
	var item = p.inventory.unique.get(id, {})
	if not item.has("gear_version"):
		return false
	GearActions.set_level(item, target)
	return _commit(p)


func grant_gear(pool: Array, roll_seed = null, source := "development") -> String:
	var p = snapshot()
	var generated = preload("res://player/equipment_generator.gd").new(roll_seed).from_pool(
		pool, source
	)
	if not generated or p.inventory.unique.has(generated.id):
		message = "No matching equipment."
		return ""
	p.inventory.unique[generated.id] = generated.record
	return generated.id if _commit(p) else ""
