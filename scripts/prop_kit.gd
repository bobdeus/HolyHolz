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
# Real half-width of each thing in metres, so a grape, a crate and a tractor keep their true proportions.
const REAL_SIZES := {
	"Acorn":0.012,"Ladybird":0.004,"Pine nut":0.007,"Pine cone":0.04,"Toadstool":0.05,"Field mouse":0.05,
	"Tree frog":0.03,"Split billet":0.2,"Axe head":0.1,"Toolbox":0.25,"Red squirrel":0.12,"Sapling":0.3,
	"Stump":0.35,"Water jug":0.12,"Chopping block":0.25,"Snowshoe hare":0.25,"Timber roll":1.0,"Sawhorse":0.5,
	"Log stack":1.2,"Handcart":0.9,"Trail sign":0.4,"Young fir":1.2,"Tall spruce":2.5,"Lumber wagon":2.5,
	"Watchtower":2.0,"Timber rack":2.0,"Ranger hut":3.0,"Sawmill":7.0,"Timber lodge":6.0,"Clock tower":3.5,
	"Scallop":0.04,"Cowrie shell":0.02,"Sand crab":0.03,"Float":0.08,"Tin can":0.04,"Glass float":0.1,
	"Hermit crab":0.04,"Mooring pin":0.1,"Lobster pot":0.35,"Lifebuoy":0.35,"Herring gull":0.25,"Barrel":0.3,
	"Fish crate":0.35,"Channel marker":0.5,"Rowboat":1.6,"Pier lamp":0.3,"Capstan":0.5,"Sail dinghy":2.0,
	"Fish stall":1.5,"Trawler":5.0,"Dock crane":3.0,"Beacon tower":2.0,"Lighthouse":3.0,"Harbour shed":6.0,
	"Cannery":8.0,"Ferry terminal":9.0,
	"Ore shard":0.015,"Meteor chip":0.012,"Glow mite":0.006,"Core sample":0.05,"Power cell":0.04,"Data reel":0.05,
	"Lunar moth":0.04,"Antenna":0.12,"Supply case":0.25,"Survey probe":0.2,"Moon hare":0.25,"Fuel drum":0.3,
	"Thruster":0.4,"Solar tile":0.5,"Rover":1.5,"Dish array":1.2,"Oxygen bank":1.0,"Landing skid":1.0,
	"Relay mast":1.5,"Moon lander":2.5,"Freight pod":2.0,"Launch gantry":3.0,"Habitat":5.0,"Deep space relay":4.0,
	"Observatory":5.0,"Freight hangar":8.0,
	"Twin cherries":0.015,"Strawberry":0.015,"Bumblebee":0.008,"Gooseberry":0.01,"Grape bunch":0.06,"Apple":0.04,
	"Pear":0.04,"Orange":0.04,"Apricot":0.025,"Banana bunch":0.12,"Watermelon":0.15,"Pineapple":0.07,"Pumpkin":0.2,
	"Cottontail":0.15,"Picking basket":0.25,"Cider barrel":0.3,"Fruit crate":0.25,"Mallard":0.2,"Market cart":1.0,
	"Apple tree":2.5,"Orchard tractor":2.0,"Farm stand":2.0,"Grain silo":3.5,"Glasshouse":6.0,"Cider mill":6.0,
}
const CLEAR_WEIGHTS := [1,2,3,5,8,13,21]

# Game footprint for a thing. A gentle power curve keeps true proportions readable from a ladybird to a mill
# (real sizes span a thousandfold); it lands each size's typical piece on that size's old radius.
static func footprint_of(specimen: String, tier: int) -> float:
	if not REAL_SIZES.has(specimen): return RADII[tier]
	return 0.035*pow(REAL_SIZES[specimen]/0.012,0.82)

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
