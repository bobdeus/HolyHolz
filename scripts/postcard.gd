class_name Postcard
extends TextureRect

const HARVESTS := ["cherries","peaches","melons","cider"]
var region := 0
var harvest := 0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var scene_name: String = HARVESTS[harvest] if region==3 else PropKit.THEMES[region]
	texture = load("res://assets/art/covers/%s.webp" % scene_name)
