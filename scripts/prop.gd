class_name FieldProp
extends RigidBody3D

const GROUND_MASK := 3
const RIM_MASK := 6
# Already dropping into the hole: only other props in the shaft and the shaft floor.
const FALLING_MASK := 2

var footprint: float
var tier: int
var points: int
var clear_weight: int
var volume: float
var specimen: String
var alive := false
var home: Vector3
var gait: float
var solid: Node3D
var solid_player: AnimationPlayer
var height: float
# Radius of hole the model drops through however it lies, and the smaller one it can get through if it
# goes in end-first.
var need: float
var need_end_first: float
# Centre of the model's bounding box in the body's own space, which stands in for its centre of mass.
var centre := Vector3.ZERO
# Farthest any part can reach from the base centre, upright or toppled.
var span: float
var hull := PackedVector3Array()
var falling := false
var counted := false
var shadow_index := 0

func build(kit: PropKit, region: int, kind: int, size_tier: int, size: float) -> void:
	specimen = PropKit.NAMES[region][kind]
	name = specimen.replace(" ","")
	alive = CreatureMotion.SPECIES.has(specimen)
	tier = size_tier
	footprint = size
	points = PropKit.POINTS[tier]
	volume = pow(footprint,3)
	clear_weight = PropKit.CLEAR_WEIGHTS[tier]
	solid = kit.solid_model(specimen)
	var form: Dictionary = kit.solid_form(specimen,footprint)
	solid.scale = Vector3.ONE*form.scale
	solid.position = form.offset
	add_child(solid)
	var box: AABB = form.box
	height = box.size.y
	need = form.need
	need_end_first = form.need_end_first
	centre = box.get_center()
	span = maxf(maxf(box.size.x,box.size.z)*0.5*1.03,height*0.78)
	hull = form.hull
	for shape: ConvexPolygonShape3D in form.shapes:
		var collider := CollisionShape3D.new()
		collider.shape = shape
		add_child(collider)
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = centre
	solid_player = solid.find_child("AnimationPlayer",true,false) as AnimationPlayer
	if alive and solid_player and solid_player.has_animation("walk"):
		solid_player.get_animation("walk").loop_mode = Animation.LOOP_LINEAR
		solid_player.play("walk",-1.0,randf_range(0.8,1.2))
		solid_player.seek(randf()*solid_player.current_animation_length)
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
		position = position.move_toward(target,dt*step_size*2.0)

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
	return global_transform*centre
