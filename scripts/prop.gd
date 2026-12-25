class_name FieldProp
extends RigidBody3D

# The paintings stand on their front edge, so the painted base sits behind the prop's real centre.
# Pulling the art this share of a footprint toward the camera puts the painted base over the body.
const ART_FORWARD := 0.8
const GROUND_MASK := 3
const RIM_MASK := 6
# Already dropping into the hole: only other props in the shaft and the shaft floor.
const FALLING_MASK := 2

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
var solid: Node3D
var solid_base := Vector3.ZERO
var solid_player: AnimationPlayer
var model_origin: Vector3
var model_scale: Vector3
var height: float
# Half-width of the collision hull, trimmed to the painting so narrow towers are not boxed in.
var girth: float
# Farthest any part can reach from the base centre, upright or toppled.
var span: float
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
	solid = kit.solid_model(specimen)
	if solid:
		solid_base = PropKit.fit(solid,girth,height)
		add_child(solid)
		model.visible = false
		if motion: motion.visible = false
		solid_player = solid.find_child("AnimationPlayer",true,false) as AnimationPlayer
		if solid_player and solid_player.has_animation("walk"):
			solid_player.get_animation("walk").loop_mode = Animation.LOOP_LINEAR
			solid_player.play("walk",-1.0,randf_range(0.8,1.2))
			solid_player.seek(randf()*solid_player.current_animation_length)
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
		# A half-step sidestep: enough to look alive, not enough to outrun a hole moving at a walking pace.
		var dodge := away.normalized()*step_size*0.5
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
	if solid: solid.position = solid_base+Vector3(0,footprint*motion.lift,0)

func _ready() -> void:
	place_art()

func place_art(lift := 0.0) -> void:
	model.global_position = global_transform*Vector3(0,model_origin.y+lift,0)+lean()*Vector3(0,0,footprint*ART_FORWARD)

# The body's tilt away from upright, without its spin about the vertical, so the painting tips with the
# body in 3D but never turns edge-on to the fixed camera.
func lean() -> Basis:
	var up := global_basis.y.normalized()
	if up.dot(Vector3.UP)>0.99999: return Basis.IDENTITY
	if up.dot(Vector3.UP)<-0.99999: return Basis(Vector3.RIGHT,PI)
	return Basis(Quaternion(Vector3.UP,up))

func loosen() -> void:
	freeze = false
	# Gravity a little stronger than true, and stronger still for bigger things in proportion to their height,
	# so a house topples at a pace you can watch instead of in slow motion (the same choice Donut County
	# made). Godot's default gravity is 9.8 world units, so true gravity is WORLD_SCALE.
	gravity_scale = maxf(PropKit.WORLD_SCALE*1.5,height*5.0)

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

# At rest the painting faces the camera; once the body tips, the painting tips with it in 3D.
func follow_tilt() -> void:
	var up := global_basis.y.normalized()
	if up.dot(Vector3.UP)>0.9995:
		if model.billboard!=BaseMaterial3D.BILLBOARD_ENABLED:
			model.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			if motion: motion.set_instance_shader_parameter("face_camera",true)
		model.scale = model_scale
		place_art()
		return
	model.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	if motion: motion.set_instance_shader_parameter("face_camera",false)
	model.global_basis = lean()*get_viewport().get_camera_3d().global_basis
	model.scale = model_scale
	place_art()

