class_name PropKit
extends RefCounted

# Model IDs also index the painted regions in each theme atlas.
const NAMES := [
	["Pine cone","Toadstool","Sapling","Split billet","Axe head","Stump","Timber roll","Toolbox","Water jug","Chopping block","Sawhorse","Young fir","Log stack","Handcart","Trail sign","Tall spruce","Ranger hut","Lumber wagon","Watchtower","Timber rack","Acorn","Ladybird","Field mouse","Red squirrel","Snowshoe hare","Tree frog","Sawmill","Timber lodge","Clock tower","Pine nut"],
	["Float","Scallop","Tin can","Glass float","Mooring pin","Lobster pot","Barrel","Lifebuoy","Fish crate","Channel marker","Rowboat","Pier lamp","Capstan","Fish stall","Sail dinghy","Lighthouse","Trawler","Dock crane","Harbour shed","Beacon tower","Cowrie shell","Sand crab","Herring gull","Hermit crab","Cannery","Ferry terminal"],
	["Core sample","Power cell","Antenna","Ore shard","Data reel","Fuel drum","Supply case","Thruster","Solar tile","Survey probe","Rover","Dish array","Oxygen bank","Landing skid","Relay mast","Moon lander","Freight pod","Launch gantry","Habitat","Deep space relay","Meteor chip","Glow mite","Moon hare","Lunar moth","Observatory","Freight hangar"],
	["Twin cherries","Strawberry","Grape bunch","Apple","Pear","Orange","Banana bunch","Watermelon","Pineapple","Pumpkin","Picking basket","Cider barrel","Fruit crate","Market cart","Apple tree","Farm stand","Glasshouse","Cider mill","Ladybird","Bumblebee","Cottontail","Mallard","Orchard tractor","Grain silo","Gooseberry","Apricot"],
]
# Each row runs from palm-sized pickups to full buildings. IDs index the theme's models.
const TIERS := [
	[[20,21,29],[0,1,22,25],[3,4,7,23],[2,5,8,9,24],[6,10,12,13,14],[11,15,17,18,19],[16,26,27,28]],
	[[1,20,21],[0,2,3,23],[4,5,7,22],[6,8,9],[10,11,12,14],[13,16,17,19],[15,18,24,25]],
	[[3,20,21],[0,1,4,23],[2,6,9,22],[5,7,8],[10,11,12,13],[14,15,16,17],[18,19,24,25]],
	[[0,1,18,19,24],[2,3,4,5,25],[6,7,8,9,20],[10,11,12,21],[13,14,22],[14,15,22,23],[16,17,23]],
]
const RADII := [0.035,0.095,0.23,0.58,1.38,3.0,6.2]
const POINTS := [2,5,12,30,80,210,650]
const ORCHARD_HARVESTS := [
	[[0,1,18,19,24,0,0],[2,3,4,5,25,2]],
	[[24,1,18,19,0],[25,4,5,25,3,25]],
	[[1,18,24,19,1],[5,2,3,4],[7,7,9,7,8,20]],
	[[0,18,24,19],[3,4,3,5,25,3],[6,8,20,7],[12,11,10,11,21]],
]
const THEMES := ["timber","coast","space","orchard"]
const CLEAR_WEIGHTS := [1,2,3,5,8,13,21]

var sheets := {}
var skins := {}
var creature_materials := {}
var regions: Dictionary

func _init() -> void:
	regions = preload("res://assets/art/subjects.json").data

func illustration(theme: int, kind: int, footprint: float) -> Sprite3D:
	var theme_name: String = THEMES[theme]
	if not sheets.has(theme):
		sheets[theme] = load("res://assets/art/props/%s.webp" % theme_name)
	var cell: Array = regions[theme_name][kind]
	var sprite := Sprite3D.new()
	sprite.texture = sheets[theme]
	sprite.region_enabled = true
	sprite.region_rect = Rect2(cell[0],cell[1],cell[2],cell[3])
	sprite.pixel_size = minf(footprint*2.17/cell[2],footprint*4.4/cell[3])
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.offset.y = cell[3]*0.45
	sprite.position.y = cell[3]*sprite.pixel_size*0.045
	return sprite

func animate_creature(theme: int, specimen: String, sprite: Sprite3D) -> CreatureMotion:
	if not creature_materials.has(theme):
		var material := ShaderMaterial.new()
		material.shader = preload("res://shaders/creature.gdshader")
		material.set_shader_parameter("sheet",sprite.texture)
		creature_materials[theme] = material
	var key := "%d/%s" % [theme,specimen]
	if not skins.has(key):
		skins[key] = CreatureMotion.make_skin(specimen,sprite,creature_materials[theme])
	var creature := CreatureMotion.new()
	creature.setup(specimen,sprite,skins[key])
	sprite.layers = 0
	sprite.add_child(creature)
	return creature
