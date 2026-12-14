extends RefCounted

const Skills = preload("res://data/abilities.gd")
const Looks = preload("res://data/looks.gd")

# Each row is one slot. Opponents use basic attacks only.
const PARTIES = [
	[
		{"title":"A1", "hp":280, "attack":17, "defense":8, "speed":33, "skill":Skills.BURST},
		{"visual": Looks.RANGED, "title":"A2", "hp":215, "attack":16, "defense":5, "speed":48, "skill":Skills.PULSE},
		{"visual": Looks.LIGHT, "title":"A3", "hp":235, "attack":22, "defense":6, "speed":36, "skill":Skills.BURST},
	],
	[
		{"title":"B1", "hp":290, "attack":18, "defense":8, "speed":34},
		{"visual": Looks.RANGED, "title":"B2", "hp":220, "attack":17, "defense":5, "speed":46},
		{"visual": Looks.LIGHT, "title":"B3", "hp":240, "attack":22, "defense":6, "speed":37},
	]
]
