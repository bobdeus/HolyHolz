class_name LevelData
extends Resource

@export var title: String
@export_enum("Timber Country", "Copper Coast", "Lunar Freight", "Orchard Valley") var region: int
@export var layout_seed: int
@export_enum("Cherries","Stone fruit","Melons","Cider apples") var harvest: int
@export_enum("Grid", "Split rows", "Spiral", "Switchback", "Ridge") var layout: int
@export_range(6,16) var columns := 8
@export_range(30,180) var duration_sec := 115
@export_range(1,100) var target_percent := 60
