# The numbers on the run summary, counted from the events alone.
class_name RunStats
extends RefCounted

var kills := 0
var dealt := 0
var taken := 0
var hexes := 0
var matches := 0
var best_combo := 0
var items := 0
var gold := 0
var killer := ""


func add(events: Array[Dictionary]) -> void:
	for e in events:
		match e.type:
			"bump":
				dealt += e.dealt
				taken += e.taken
			"enemy_attack", "hero_hurt":
				taken += e.dealt
			"shot":
				if e.hit == "hero":
					taken += e.dealt
			"hurt":
				if e.foe and e.cause != "shot":
					dealt += e.dealt
			"kill":
				if e.cause != "shot":
					kills += 1
			"match":
				matches += 1
				hexes += e.size
				best_combo = maxi(best_combo, e.combo)
			"loot":
				items += 1
			"gold":
				gold += e.amount
			"pickup":
				if e.op == "gold":
					gold += e.amount
			"hero_died":
				killer = e.cause
