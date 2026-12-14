class_name Routes
extends RefCounted

const STAGES: Array[LevelData] = [
	preload("res://data/levels/level_01.tres"),
	preload("res://data/levels/level_21.tres"),
	preload("res://data/levels/level_02.tres"),
	preload("res://data/levels/level_03.tres"),
	preload("res://data/levels/level_04.tres"),
	preload("res://data/levels/level_22.tres"),
	preload("res://data/levels/level_05.tres"),
	preload("res://data/levels/level_06.tres"),
	preload("res://data/levels/level_07.tres"),
	preload("res://data/levels/level_08.tres"),
	preload("res://data/levels/level_09.tres"),
	preload("res://data/levels/level_23.tres"),
	preload("res://data/levels/level_10.tres"),
	preload("res://data/levels/level_11.tres"),
	preload("res://data/levels/level_12.tres"),
	preload("res://data/levels/level_13.tres"),
	preload("res://data/levels/level_14.tres"),
	preload("res://data/levels/level_15.tres"),
	preload("res://data/levels/level_24.tres"),
	preload("res://data/levels/level_16.tres"),
	preload("res://data/levels/level_17.tres"),
	preload("res://data/levels/level_18.tres"),
	preload("res://data/levels/level_19.tres"),
	preload("res://data/levels/level_20.tres"),
]
const REGIONS := ["Timber Country", "Copper Coast", "Lunar Freight", "Orchard Valley"]
const COLORS := [
	["bfc88d", "304e3b", "f4bd65", "c5623f", "819069"],
	["b5d2bd", "244e54", "f6c868", "ce654c", "6b9a98"],
	["b9adc6", "433956", "f4c970", "ce7157", "85849c"],
	["cfce8e", "355537", "ffca63", "bf4643", "8ca65b"],
]

static func save_id(stage: int) -> int:
	return STAGES[stage].resource_path.get_file().get_basename().trim_prefix("level_").to_int()-1

static func color(kit: int, index: int) -> Color:
	return Color(COLORS[kit][index])
