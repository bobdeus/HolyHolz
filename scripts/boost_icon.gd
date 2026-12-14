class_name BoostIcon
extends TextureRect

var magnet := false

func _ready() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	texture = preload("res://assets/art/ui/magnet.webp") if magnet else preload("res://assets/art/ui/speed-up.webp")
