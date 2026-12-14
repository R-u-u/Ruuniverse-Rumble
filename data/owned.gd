extends RefCounted

var definition: Dictionary
var instance_id := ""
var level := 1
var prestige := 0
var equipment := {}
var skin := ""
var ability_levels := {}
var modifiers := []
var replacements := {}
var patches := {}


func _init(hero: Dictionary):
	definition = hero


func resolve(slot: String) -> Dictionary:
	var result: Dictionary = replacements.get(slot, definition[slot]).duplicate(true)
	result.level = ability_levels.get(slot, 1)
	result.merge(patches.get(slot, {}), true)
	return result
