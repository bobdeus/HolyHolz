class_name FieldProp
extends RigidBody3D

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
var falling := false
var counted := false
var shadow_index := 0
var last_wobble := -1000

func build(kit: PropKit, region: int, kind: int, size_tier: int) -> void:
	specimen = PropKit.NAMES[region][kind]
	name = specimen.replace(" ","")
	alive = CreatureMotion.SPECIES.has(specimen)
	tier = size_tier
	footprint = PropKit.RADII[tier]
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
	var shape := BoxShape3D.new()
	shape.size = Vector3(footprint*1.75,height*0.78,footprint*1.55)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = shape.size.y / 2.0
	add_child(collider)
	collision_layer = 2
	collision_mask = 3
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
	model.position.y = model_origin.y+footprint*motion.lift
	if freeze:
		position = position.move_toward(target,dt*step_size*2.0*motion.stride)

func drop() -> void:
	falling = true
	freeze = false
	sleeping = false
	# Once the entire footprint fits, other bodies cannot jam the captured prop.
	collision_layer = 0
	collision_mask = 0
	model.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	if motion:
		motion.set_instance_shader_parameter("face_camera",false)
	model.global_basis = get_viewport().get_camera_3d().global_basis
	linear_velocity.y = -4.2
	angular_velocity = Vector3(1.6,0.3,-1.0)

func sink(center: Vector3) -> bool:
	var depth := 0.30 + minf(height*0.50,3.4)
	var progress := clampf(-position.y/depth,0,1)
	model.scale = model_scale * lerpf(1.0,0.12,progress)
	var pull := (center-position)*12
	linear_velocity = Vector3(pull.x,minf(-1.9-footprint*0.65,linear_velocity.y),pull.z)
	return progress>=1.0

func rock(now: int) -> void:
	if now - last_wobble > 650:
		last_wobble = now
		apply_torque_impulse(Vector3(0.18,0,0.15)*mass)
