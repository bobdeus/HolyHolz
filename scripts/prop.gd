class_name FieldProp
extends RigidBody3D

# The paintings stand on their front edge, so the painted base sits behind the prop's real centre.
# Pulling the art this share of a footprint toward the camera puts the painted base over the body.
const ART_FORWARD := 0.8
const GROUND_MASK := 3
const RIM_MASK := 6

# The beveled base keeps the full width and depth while letting a near-fit corner tip through.
const BASE_OUTLINE := [
	Vector2(-0.875,-0.525),Vector2(-0.625,-0.775),Vector2(0.625,-0.775),Vector2(0.875,-0.525),
	Vector2(0.875,0.525),Vector2(0.625,0.775),Vector2(-0.625,0.775),Vector2(-0.875,0.525),
]

var footprint: float
var tier: int
var points: int
var clear_weight: int
var volume: float
var specimen: String
var alive := false
var home: Vector3
var gait: float
var model: Sprite3D
var motion: CreatureMotion
var model_origin: Vector3
var model_scale: Vector3
var height: float
# Half-width of the collision hull, trimmed to the painting so narrow towers are not boxed in.
var girth: float
# Farthest any part can reach from the base centre, upright or toppled.
var span: float
var shrink := 1.0
var hull := PackedVector3Array()
var falling := false
var counted := false
var shadow_index := 0

func build(kit: PropKit, region: int, kind: int, size_tier: int) -> void:
	specimen = PropKit.NAMES[region][kind]
	name = specimen.replace(" ","")
	alive = CreatureMotion.SPECIES.has(specimen)
	tier = size_tier
	footprint = PropKit.footprint_of(specimen,tier)
	points = PropKit.POINTS[tier]
	volume = pow(footprint,3)
	clear_weight = PropKit.CLEAR_WEIGHTS[tier]
	model = kit.illustration(region,kind,footprint)
	if alive:
		motion = kit.animate_creature(region,specimen,model)
	model_origin = model.position
	model_scale = model.scale
	height = model.region_rect.size.y*model.pixel_size
	add_child(model)
	girth = minf(footprint,model.region_rect.size.x*model.pixel_size*0.5)
	span = maxf(girth*1.03,height*0.78)
	for corner: Vector2 in BASE_OUTLINE:
		var foot := Vector3(corner.x*girth,0,corner.y*girth)
		hull.append(foot)
		hull.append(foot+Vector3.UP*height*0.78)
	var shape := ConvexPolygonShape3D.new()
	shape.points = hull
	var collider := CollisionShape3D.new()
	collider.shape = shape
	add_child(collider)
	collision_layer = 2
	collision_mask = GROUND_MASK
	# The hole's rim teleports underneath resting props, which never wakes a sleeping body.
	can_sleep = false
	freeze = true
	if alive: freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	mass = 0.8 + tier * 1.1

func roam(time: float, dt: float, hole: Vector3) -> void:
	if falling: return
	var t := time*(0.90+0.17*sin(gait))+gait
	var step_size := footprint*2.3
	var target := home + Vector3(sin(t),0,sin(t*1.61+gait))*step_size
	var away := Vector2(position.x-hole.x,position.z-hole.z)
	if away.length_squared() < step_size*step_size*4:
		var dodge := away.normalized()*step_size
		target += Vector3(dodge.x,0,dodge.y)
	var delta := target-position
	if freeze and delta.length_squared()>0.000001:
		rotation.y = lerp_angle(rotation.y,atan2(delta.x,delta.z),minf(1,dt*8))
		if absf(delta.x)>footprint*0.24:
			model.flip_h = delta.x*motion.painted_facing<0
	motion.pose(time,gait,model.flip_h)
	if freeze:
		position = position.move_toward(target,dt*step_size*2.0*motion.stride)
	place_art(footprint*motion.lift)

func _ready() -> void:
	place_art()

func place_art(lift := 0.0) -> void:
	var upright := maxf(global_basis.y.normalized().y,0.0)
	model.global_position = global_transform*Vector3(0,model_origin.y+lift,0)+Vector3(0,0,footprint*ART_FORWARD*shrink*upright)

func loosen() -> void:
	freeze = false
	# The hole crosses 2-20 of its own widths a second; at true gravity a prop would still be
	# tipping when the far lip slides back under it.
	gravity_scale = 3.0

func settle() -> void:
	if falling or freeze: return
	# Animals get back on their feet.
	if alive:
		rotation = Vector3(0,rotation.y,0)
		position.y = 0.004
	else:
		lie_on_ground()
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	collision_mask = GROUND_MASK
	freeze = true
	follow_tilt()

# A prop the hole leaves behind half-tipped would freeze poking through the floor. Nearly upright
# ones stand back up; the rest fall the rest of the way onto their side, resting on the ground.
func lie_on_ground() -> void:
	var up := global_basis.y.normalized()
	var flat := Vector3(up.x,0,up.z)
	var turned := up.y<0.999
	if up.y>0.75 or flat.length_squared()<0.0001:
		global_basis = Basis(Vector3.UP,global_rotation.y).scaled(global_basis.get_scale())
	elif absf(up.y)>0.001:
		var axis := up.cross(flat.normalized()).normalized()
		global_basis = Basis(axis,up.angle_to(flat)) * global_basis
	var lowest := INF
	for point in hull:
		lowest = minf(lowest,(global_transform*point).y)
	if turned or lowest<0.0:
		position.y -= lowest-0.004

func centroid() -> Vector3:
	return global_transform*Vector3(0,height*0.39,0)

# Painted props are flat cards facing the camera, so a 3D lean would turn them edge-on.
# Instead, roll the card on screen to where the body's top points and squash it as that top
# swings toward or away from the viewer.
func follow_tilt() -> void:
	var up := global_basis.y.normalized()
	if up.dot(Vector3.UP)>0.9995:
		if model.billboard!=BaseMaterial3D.BILLBOARD_ENABLED:
			model.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			if motion: motion.set_instance_shader_parameter("face_camera",true)
		model.scale = model_scale*shrink
		place_art()
		return
	model.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	if motion: motion.set_instance_shader_parameter("face_camera",false)
	var view := get_viewport().get_camera_3d().global_basis
	var on_screen := Vector2(up.dot(view.x),up.dot(view.y))
	var upright_length := Vector3.UP.dot(view.y)
	var stretch := clampf(on_screen.length()/upright_length,0.55,1.15)
	model.global_basis = view.rotated(view.z,-atan2(on_screen.x,on_screen.y))
	model.scale = model_scale*shrink*Vector3(1,stretch,1)
	place_art()

func drop(hole_center: Vector3) -> void:
	falling = true
	freeze = false
	# Its weight is over the opening, so it topples in head-first toward the middle rather than sinking upright.
	var inward := Vector3(hole_center.x-position.x,0,hole_center.z-position.z)
	if inward.length_squared()>0.000001:
		angular_velocity += Vector3.UP.cross(inward.normalized())*clampf(4.0/sqrt(footprint+0.05),3.0,14.0)
	# Deep enough that nothing can pull it back out; stop it snagging on what follows it in.
	collision_layer = 0
	collision_mask = 0

func sink(center: Vector3) -> bool:
	var depth := 0.30 + minf(height*0.50,3.4)
	var progress := clampf(-position.y/depth,0,1)
	shrink = lerpf(1.0,0.12,progress)
	var pull := Vector3(center.x-position.x,0,center.z-position.z)*4.0
	pull = pull.limit_length(0.4+footprint*1.8)
	linear_velocity = Vector3(pull.x,minf(-1.9-footprint*0.65,linear_velocity.y),pull.z)
	return progress>=1.0
