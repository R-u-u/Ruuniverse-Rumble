extends RefCounted

var definition: Dictionary
var instance_id := ""
var level := 1
var prestige := 0
var equipment := {}
var items := {}
var skin := ""
var ability_levels := {}
var modifiers := []
var replacements := {}
var patches := {}


func _init(hero: Dictionary):
	definition = hero


func resolve(slot: String) -> Dictionary:
	return preload("res://data/skill_resolver.gd").resolve(self, slot)
