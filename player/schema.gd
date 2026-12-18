extends RefCounted

const Roster = preload("res://data/roster.gd")
const Gear = preload("res://data/equipment.gd")
const VERSION = 2
const LIMIT = 9007199254740991
const PARTY_SIZE = 3
const MONEY = ["Drachma", "RuuCoin", "Ambrosia", "Halcyon Gems"]
const SLOTS = ["catalyst", "passive1", "passive2", "climax"]


static func uid() -> String:
	return Crypto.new().generate_random_bytes(16).hex_encode()


static func catalog() -> Dictionary:
	var result := {}
	for side in Roster.PARTIES:
		for hero in side:
			result[hero.id] = hero
	return result


static func starter() -> Dictionary:
	var created := Time.get_datetime_string_from_system(true) + "Z"
	var heroes := {}
	var party := []
	for id in catalog():
		var instance := "starter-" + str(id)
		heroes[instance] = {
			"definition": id,
			"level": 1,
			"prestige": 0,
			"equipment": {},
			"skin": "",
			"ability_levels": {"catalyst": 1, "passive1": 1, "passive2": 1, "climax": 1},
			"unlocked": true,
			"acquired_at": created,
			"source": "development"
		}
		if party.size() < PARTY_SIZE:
			party.append(instance)
	var wallet := {}
	for key in MONEY:
		wallet[key] = 0
	return {
		"schema": VERSION,
		"profile_id": uid(),
		"display_name": "Tester",
		"created_at": created,
		"playtime_ms": 0,
		"heroes": heroes,
		"party": party,
		"currencies": wallet,
		"inventory": {"stacks": {}, "unique": {}},
		"campaign": {}
	}


static func whole(value, minimum := 0) -> bool:
	return (
		(value is int or value is float)
		and value >= minimum
		and value <= LIMIT
		and value == floor(value)
	)


static func named(value) -> bool:
	return value is String and not value.strip_edges().is_empty()


static func timestamp(value) -> bool:
	if not named(value) or value.length() != 20 or not value.ends_with("Z"):
		return false
	if not value.match("????-??-??T??:??:??Z"):
		return false
	var digits = value.replace("-", "").replace(":", "").replace("T", "").replace("Z", "")
	if digits.length() != 14 or not digits.is_valid_int():
		return false
	var stamp = Time.get_datetime_dict_from_datetime_string(value.left(19), false)
	if stamp.is_empty():
		return false
	return Time.get_datetime_string_from_datetime_dict(stamp, false) + "Z" == value


static func levels(values, keys, minimum) -> bool:
	if not values is Dictionary or values.size() != keys.size():
		return false
	for key in keys:
		if not whole(values.get(key), minimum):
			return false
		values[key] = int(values[key])
	return true


static func valid_inventory(inv) -> bool:
	if (
		not inv is Dictionary
		or not inv.get("stacks") is Dictionary
		or not inv.get("unique") is Dictionary
	):
		return false
	if not levels(inv.stacks, inv.stacks.keys(), 1):
		return false
	for key in inv.stacks:
		if not named(key):
			return false
	for key in inv.unique:
		var item = inv.unique[key]
		if not named(key) or not item is Dictionary or not named(item.get("item")):
			return false
		if (
			not whole(item.get("level"), 1)
			or not whole(item.get("upgrade"))
			or not item.get("attributes") is Dictionary
		):
			return false
		item.level = int(item.level)
		item.upgrade = int(item.upgrade)
		if item.has("gear_version") or item.has("gear_rolls"):
			if (
				not Gear.valid_instance(key, item)
				or not timestamp(item.get("acquired_at"))
				or not named(item.get("source"))
			):
				return false
			continue
		for stat in item.attributes:
			var value = item.attributes[stat]
			if not named(stat) or not (value is int or value is float) or not is_finite(value):
				return false
	return true


# Work on a private candidate. Godot JSON parses integer fields as floats.
static func validate(p: Dictionary) -> bool:
	if (
		p.get("schema") != VERSION
		or not named(p.get("profile_id"))
		or not named(p.get("display_name"))
	):
		return false
	if (
		not timestamp(p.get("created_at"))
		or not whole(p.get("playtime_ms"))
		or not p.get("campaign") is Dictionary
	):
		return false
	p.schema = VERSION
	p.playtime_ms = int(p.playtime_ms)
	if not levels(p.get("currencies"), MONEY, 0) or not valid_inventory(p.get("inventory")):
		return false
	if (
		not p.get("heroes") is Dictionary
		or not p.get("party") is Array
		or p.party.size() != PARTY_SIZE
	):
		return false
	var assigned := {}
	var definitions := catalog()
	for key in p.heroes:
		var h = p.heroes[key]
		if (
			not named(key)
			or not h is Dictionary
			or not h.get("definition") is String
			or not definitions.has(h.definition)
		):
			return false
		if (
			not whole(h.get("level"), 1)
			or not whole(h.get("prestige"))
			or not levels(h.get("ability_levels"), SLOTS, 1)
		):
			return false
		h.level = int(h.level)
		h.prestige = int(h.prestige)
		if (
			not h.get("unlocked") is bool
			or not h.get("skin") is String
			or not h.get("equipment") is Dictionary
		):
			return false
		if not named(h.get("source")) or not timestamp(h.get("acquired_at")):
			return false
		for slot in h.equipment:
			var ref = h.equipment[slot]
			if not named(ref) or not p.inventory.unique.has(ref):
				return false
			var item = p.inventory.unique[ref]
			if item.has("gear_version"):
				if (
					assigned.has(ref)
					or Gear.definitions[item.item].slot != slot
					or not Gear.compatible(Gear.definitions[item.item], definitions[h.definition])
				):
					return false
				assigned[ref] = true
	for key in p.party:
		if (
			not named(key)
			or not p.heroes.has(key)
			or not p.heroes[key].unlocked
			or p.party.count(key) != 1
		):
			return false
	return true


static func decode(text: String) -> Dictionary:
	var parser := JSON.new()
	if parser.parse(text) != OK or not parser.data is Dictionary:
		return {"error": "Malformed JSON"}
	var p: Dictionary = parser.data
	if not whole(p.get("schema"), 1):
		return {"error": "Invalid version"}
	var original := int(p.schema)
	if original > VERSION:
		return {"error": "Newer schema %d" % original, "incompatible": true}
	while p.schema < VERSION:
		match int(p.schema):
			1:
				if not whole(p.get("playtime_seconds")) or p.has("playtime_ms"):
					return {"error": "Invalid v1 playtime"}
				p.playtime_ms = p.playtime_seconds * 1000
				p.erase("playtime_seconds")
				p.schema = 2
			_:
				return {"error": "Unsupported version", "incompatible": true}
	if not validate(p):
		return {"error": "Invalid profile fields or references"}
	return {"data": p, "migrated": original != VERSION}
