extends RefCounted

const Skills = preload("res://data/abilities.gd")

# Each row is one slot. Opponents use basic attacks only.
const PARTIES = [
	[
		{"title":"A1", "hp":280, "attack":17, "defense":8, "speed":33, "skill":Skills.BURST},
		{"title":"A2", "hp":215, "attack":16, "defense":5, "speed":48, "skill":Skills.PULSE},
		{"title":"A3", "hp":235, "attack":22, "defense":6, "speed":36, "skill":Skills.BURST},
	],
	[
		{"title":"B1", "hp":290, "attack":18, "defense":8, "speed":34},
		{"title":"B2", "hp":220, "attack":17, "defense":5, "speed":46},
		{"title":"B3", "hp":240, "attack":22, "defense":6, "speed":37},
	]
]
