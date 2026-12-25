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

# World units per real metre. Everything keeps its true size; the scale only keeps the smallest pieces
# large enough for the physics engine's contact tolerances.
const WORLD_SCALE := 8.0

static func footprint_of(specimen: String, tier: int) -> float:
	if not REAL_SIZES.has(specimen): return RADII[tier]*WORLD_SCALE*0.3
	return REAL_SIZES[specimen]*WORLD_SCALE

# One CC0 model (Kenney, kenney.nl) per kind, shown at the kind's true size.
const MODELS := {
	"Pine cone":"res://assets/models/nature-kit/tree_pineSmallC.glb",
	"Toadstool":"res://assets/models/nature-kit/mushroom_red.glb",
	"Sapling":"res://assets/models/nature-kit/tree_small.glb",
	"Split billet":"res://assets/models/survival-kit/resource-wood.glb",
	"Axe head":"res://assets/models/survival-kit/tool-axe.glb",
	"Stump":"res://assets/models/nature-kit/stump_roundDetailed.glb",
	"Timber roll":"res://assets/models/nature-kit/log_large.glb",
	"Toolbox":"res://assets/models/survival-kit/chest.glb",
	"Water jug":"res://assets/models/survival-kit/bucket.glb",
	"Chopping block":"res://assets/models/nature-kit/stump_square.glb",
	"Sawhorse":"res://assets/models/survival-kit/workbench.glb",
	"Young fir":"res://assets/models/nature-kit/tree_pineTallA.glb",
	"Log stack":"res://assets/models/nature-kit/log_stackLarge.glb",
	"Handcart":"res://assets/models/fantasy-town-kit/cart.glb",
	"Trail sign":"res://assets/models/nature-kit/sign.glb",
	"Tall spruce":"res://assets/models/nature-kit/tree_pineTallD_detailed.glb",
	"Ranger hut":"res://assets/models/city-kit-suburban/building-type-c.glb",
	"Lumber wagon":"res://assets/models/holiday-kit/train-wagon-logs.glb",
	"Watchtower":"res://assets/models/pirate-kit/tower-watch.glb",
	"Timber rack":"res://assets/models/nature-kit/log_stack.glb",
	"Acorn":"res://assets/models/food-kit/coconut.glb",
	"Ladybird":"res://assets/models/cube-pets/animal-beetle.glb",
	"Field mouse":"res://assets/models/cube-pets/animal-mouse.glb",
	"Red squirrel":"res://assets/models/cube-pets/animal-squirrel.glb",
	"Snowshoe hare":"res://assets/models/cube-pets/animal-bunny.glb",
	"Tree frog":"res://assets/models/cube-pets/animal-axolotl.glb",
	"Sawmill":"res://assets/models/fantasy-town-kit/watermill-wide.glb",
	"Timber lodge":"res://assets/models/city-kit-suburban/building-type-h.glb",
	"Clock tower":"res://assets/models/pirate-kit/tower-complete-large.glb",
	"Pine nut":"res://assets/models/food-kit/cookie.glb",
	"Float":"res://assets/models/watercraft-kit/buoy.glb",
	"Scallop":"res://assets/models/food-kit/mussel-open.glb",
	"Tin can":"res://assets/models/food-kit/can-small.glb",
	"Glass float":"res://assets/models/pirate-kit/bottle.glb",
	"Mooring pin":"res://assets/models/fantasy-town-kit/pillar-wood.glb",
	"Lobster pot":"res://assets/models/survival-kit/box-open.glb",
	"Barrel":"res://assets/models/pirate-kit/barrel.glb",
	"Lifebuoy":"res://assets/models/food-kit/donut.glb",
	"Fish crate":"res://assets/models/pirate-kit/crate.glb",
	"Channel marker":"res://assets/models/watercraft-kit/arrow-standing.glb",
	"Rowboat":"res://assets/models/watercraft-kit/boat-row-small.glb",
	"Pier lamp":"res://assets/models/fantasy-town-kit/lantern.glb",
	"Capstan":"res://assets/models/survival-kit/barrel-open.glb",
	"Fish stall":"res://assets/models/fantasy-town-kit/stall-green.glb",
	"Sail dinghy":"res://assets/models/watercraft-kit/boat-sail-a.glb",
	"Lighthouse":"res://assets/models/pirate-kit/tower-complete-small.glb",
	"Trawler":"res://assets/models/watercraft-kit/boat-fishing-small.glb",
	"Dock crane":"res://assets/models/city-kit-industrial/water-tower.glb",
	"Harbour shed":"res://assets/models/watercraft-kit/boat-house-a.glb",
	"Beacon tower":"res://assets/models/pirate-kit/tower-base-door.glb",
	"Cowrie shell":"res://assets/models/food-kit/mussel.glb",
	"Sand crab":"res://assets/models/cube-pets/animal-crab.glb",
	"Herring gull":"res://assets/models/cube-pets/animal-eagle.glb",
	"Hermit crab":"res://assets/models/cube-pets/animal-crab.glb",
	"Cannery":"res://assets/models/city-kit-industrial/building-c.glb",
	"Ferry terminal":"res://assets/models/city-kit-industrial/building-f.glb",
	"Core sample":"res://assets/models/space-kit/pipe_end.glb",
	"Power cell":"res://assets/models/space-kit/barrel.glb",
	"Antenna":"res://assets/models/space-kit/machine_wireless.glb",
	"Ore shard":"res://assets/models/space-kit/rock_crystals.glb",
	"Data reel":"res://assets/models/space-kit/pipe_ring.glb",
	"Fuel drum":"res://assets/models/space-kit/barrels.glb",
	"Supply case":"res://assets/models/survival-kit/box.glb",
	"Thruster":"res://assets/models/space-kit/rocket_finsA.glb",
	"Solar tile":"res://assets/models/city-kit-industrial/solar-panel-flat.glb",
	"Survey probe":"res://assets/models/space-kit/satelliteDish.glb",
	"Rover":"res://assets/models/space-kit/rover.glb",
	"Dish array":"res://assets/models/space-kit/satelliteDish_large.glb",
	"Oxygen bank":"res://assets/models/space-kit/machine_barrelLarge.glb",
	"Landing skid":"res://assets/models/space-kit/supports_low.glb",
	"Relay mast":"res://assets/models/space-kit/machine_wirelessCable.glb",
	"Moon lander":"res://assets/models/space-kit/craft_miner.glb",
	"Freight pod":"res://assets/models/space-kit/craft_cargoA.glb",
	"Launch gantry":"res://assets/models/space-kit/supports_high.glb",
	"Habitat":"res://assets/models/space-kit/hangar_roundA.glb",
	"Deep space relay":"res://assets/models/space-kit/satelliteDish_detailed.glb",
	"Meteor chip":"res://assets/models/space-kit/meteor_half.glb",
	"Glow mite":"res://assets/models/cube-pets/animal-caterpillar.glb",
	"Moon hare":"res://assets/models/cube-pets/animal-jackalope.glb",
	"Lunar moth":"res://assets/models/cube-pets/animal-bee.glb",
	"Observatory":"res://assets/models/space-kit/hangar_roundGlass.glb",
	"Freight hangar":"res://assets/models/space-kit/hangar_largeA.glb",
	"Twin cherries":"res://assets/models/food-kit/cherries.glb",
	"Strawberry":"res://assets/models/food-kit/strawberry.glb",
	"Grape bunch":"res://assets/models/food-kit/grapes.glb",
	"Apple":"res://assets/models/food-kit/apple.glb",
	"Pear":"res://assets/models/food-kit/pear.glb",
	"Orange":"res://assets/models/food-kit/orange.glb",
	"Banana bunch":"res://assets/models/food-kit/banana.glb",
	"Watermelon":"res://assets/models/food-kit/watermelon.glb",
	"Pineapple":"res://assets/models/food-kit/pineapple.glb",
	"Pumpkin":"res://assets/models/food-kit/pumpkin.glb",
	"Picking basket":"res://assets/models/food-kit/bowl.glb",
	"Cider barrel":"res://assets/models/food-kit/barrel.glb",
	"Fruit crate":"res://assets/models/survival-kit/box.glb",
	"Market cart":"res://assets/models/fantasy-town-kit/cart-high.glb",
	"Apple tree":"res://assets/models/nature-kit/tree_oak.glb",
	"Farm stand":"res://assets/models/fantasy-town-kit/stall-red.glb",
	"Glasshouse":"res://assets/models/space-kit/hangar_roundGlass.glb",
	"Cider mill":"res://assets/models/fantasy-town-kit/watermill.glb",
	"Bumblebee":"res://assets/models/cube-pets/animal-bee.glb",
	"Cottontail":"res://assets/models/cube-pets/animal-bunny.glb",
	"Mallard":"res://assets/models/cube-pets/animal-mallard.glb",
	"Orchard tractor":"res://assets/models/holiday-kit/train-locomotive.glb",
	"Grain silo":"res://assets/models/city-kit-industrial/detail-tank-large.glb",
	"Gooseberry":"res://assets/models/food-kit/lemon.glb",
	"Apricot":"res://assets/models/food-kit/tomato.glb",
}
var model_scenes := {}
var outlines := {}
var forms := {}

func solid_model(specimen: String) -> Node3D:
	if not model_scenes.has(specimen): model_scenes[specimen] = load(MODELS[specimen])
	return model_scenes[specimen].instantiate()

# Bounding box and convex outline of a model at its authored scale, worked out once per kind.
var baked_hulls := {}

# Convex pieces per model, baked by tools/bake_hulls.gd: a windmill's sails or a cart's wheels get their own
# pieces instead of one shrink-wrap around the whole thing.
func pieces_of(path: String) -> Array:
	if baked_hulls.is_empty():
		baked_hulls = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/hulls.json"))
	var pieces: Array = []
	for flat: Array in baked_hulls.get(path,[]):
		var points := PackedVector3Array()
		for i in range(0,flat.size(),3): points.append(Vector3(flat[i],flat[i+1],flat[i+2]))
		pieces.append(points)
	return pieces

func outline(specimen: String) -> Dictionary:
	if outlines.has(specimen): return outlines[specimen]
	var solid := solid_model(specimen)
	var box := AABB()
	var first := true
	var whole := PackedVector3Array()
	var stack: Array = [[solid,Transform3D.IDENTITY]]
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var node: Node3D = item[0]
		var to_root: Transform3D = item[1]
		if node is MeshInstance3D and node.mesh:
			var piece: AABB = to_root*node.mesh.get_aabb()
			box = piece if first else box.merge(piece)
			first = false
			var convex: ConvexPolygonShape3D = node.mesh.create_convex_shape(true,true)
			if convex:
				for point in convex.points: whole.append(to_root*point)
		for child in node.get_children():
			if child is Node3D: stack.append([child,to_root*child.transform])
	solid.free()
	var pieces := pieces_of(MODELS.get(specimen,""))
	if pieces.is_empty(): pieces = [whole]
	outlines[specimen] = {box = box, pieces = pieces}
	return outlines[specimen]

# The model scaled so its wider horizontal half-width is the given footprint, standing on its base and
# centred on the body, with collision pieces that match it.
func solid_form(specimen: String, footprint: float) -> Dictionary:
	var key := "%s@%f" % [specimen,footprint]
	if forms.has(key): return forms[key]
	var shape_of := outline(specimen)
	var box: AABB = shape_of.box
	var scale := footprint/maxf(maxf(box.size.x,box.size.z)*0.5,0.0001)
	var offset := Vector3(-box.get_center().x*scale,-box.position.y*scale,-box.get_center().z*scale)
	var hull := PackedVector3Array()
	var shapes: Array[ConvexPolygonShape3D] = []
	for piece: PackedVector3Array in shape_of.pieces:
		var points := PackedVector3Array()
		for point in piece:
			# The baked pieces are a close fit, not exact; none may reach below the model's base.
			var at := point*scale+offset
			points.append(Vector3(at.x,maxf(at.y,0.0),at.z))
		hull.append_array(points)
		var shape := ConvexPolygonShape3D.new()
		shape.points = points
		shapes.append(shape)
	var scaled := AABB(box.position*scale+offset,box.size*scale)
	forms[key] = {
		scale = scale, offset = offset, hull = hull, shapes = shapes, box = scaled,
	}
	var fits := fit_radii(hull,scaled.get_center().y)
	forms[key].need = fits.max()
	forms[key].need_end_first = fits.min()
	return forms[key]

# The hole each way up the object needs: standing, or resting on either side. Each is the widest the object
# reaches from that axis. The largest is what it needs however it lands; the smallest is what it needs if
# it happens to go in end-first.
static func fit_radii(hull: PackedVector3Array, middle: float) -> Array[float]:
	var upright := 0.0
	var along_x := 0.0
	var along_z := 0.0
	for p in hull:
		var y := p.y-middle
		upright = maxf(upright,p.x*p.x+p.z*p.z)
		along_x = maxf(along_x,y*y+p.z*p.z)
		along_z = maxf(along_z,p.x*p.x+y*y)
	return [sqrt(upright),sqrt(along_x),sqrt(along_z)]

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
