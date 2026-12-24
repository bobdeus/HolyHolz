class_name Clearing
extends Node3D

signal collected(points: int, combo: int, gift: String, big: bool)
signal finished
signal steered
const START_RADIUS := 0.055
# Share of each size's pieces (by volume) the hole must swallow before the next size fits.
const UNLOCK_SHARES := [0.13,0.15,0.16,0.18,0.22,0.27]
const BAND_IN := [0.18,0.85,2.25,4.7,8.9,15.8,27.0]
const BAND_OUT := [2.6,5.4,9.5,15.0,20.5,27.0,35.0]
const BASE_COUNTS := [260,165,105,60,30,16,5]
# Pieces up to this size are laid out in groups; bigger ones stand alone.
const GROUPED_TIERS := 4
const GROUP_SIZES := [Vector2i(10,26),Vector2i(7,16),Vector2i(5,10),Vector2i(3,6)]
enum Pattern {GRID, ROW, RING, ARC, CLUMP, WAVE}
# Each layout leans on a few patterns so clearings read differently.
const LAYOUT_PATTERNS := [
	[Pattern.GRID,Pattern.GRID,Pattern.ROW,Pattern.CLUMP],
	[Pattern.ROW,Pattern.ROW,Pattern.GRID,Pattern.WAVE],
	[Pattern.RING,Pattern.ARC,Pattern.ARC,Pattern.CLUMP],
	[Pattern.WAVE,Pattern.WAVE,Pattern.ROW,Pattern.ARC],
	[Pattern.CLUMP,Pattern.CLUMP,Pattern.RING,Pattern.WAVE],
]
# The hole is a real gap in a collar of ground that travels with it. The collar is only a thin lip:
# it teleports every frame, and deep walls would slice into half-swallowed props and fling them out.
const RIM_SEGMENTS := 48
const RIM_REACH := 8.0
const RIM_LIP := 0.12
const SHAFT_DEPTH := 6.0
var stage: int
var radius := START_RADIUS
# Real sizes differ by clearing, so the hole starts just big enough for the typical smallest piece.
var start_radius := START_RADIUS
var suction_scale := 1.0
var extent: float
var total := 0
var eaten := 0
var score := 0
var seconds: float
var combo := 0
var max_combo := 0
var combo_left := 0.0
var magnet_left := 0.0
var speed_left := 0.0
var speed_charges := 0
var magnet_charges := 0
var roam_time := 0.0
var creatures: Array[FieldProp] = []
var elapsed_volume := 0.0
# Growth paid per unit of swallowed volume, by size, worked out from how many pieces the clearing holds.
var growth_rates: Array[float] = []
# Typical footprint of each size in this clearing; the next size "fits" once its typical piece does.
var size_marks: Array[float] = []
var fitting_tier := 0
var new_size_left := 0.0
var since_swallow := 0.0
var guide_left := 0.0
var guide_text := ""
var pulse := 0.0
var started_moving := false
var ending := false
var anchor := Vector2.ZERO
var pointer := -1
var drag := Vector2.ZERO
var hole := Node3D.new()
var sensor := Area3D.new()
var shape := CylinderShape3D.new()
var pit := Node3D.new()
var rim := StaticBody3D.new()
var rim_shapes: Array[ConvexPolygonShape3D] = []
var pit_floor := BoxShape3D.new()
var pit_floor_collider := CollisionShape3D.new()
var rim_radius := -1.0
var near: Array[FieldProp] = []
var hole_velocity := Vector3.ZERO
var falling: Array[FieldProp] = []
var ground_mat := ShaderMaterial.new()
var pit_mat := ShaderMaterial.new()
var shadow_mat := ShaderMaterial.new()
var lot_mat := ShaderMaterial.new()
var shadows := MultiMesh.new()
var camera := Camera3D.new()
var kit := PropKit.new()
var pack: LevelData
var region: int
var rng := RandomNumberGenerator.new()
var camera_center := Vector3.ZERO

func _ready() -> void:
	pack = Routes.STAGES[stage]
	region = pack.region
	rng.seed = pack.layout_seed
	seconds = pack.duration_sec
	extent = 41.0+(pack.columns-8)*1.2
	lot_mat.shader = preload("res://shaders/lot.gdshader")
	lot_mat.set_shader_parameter("region",region)
	lot_mat.set_shader_parameter("paving",Routes.color(region,0).lerp(Color("b39578"),0.47))
	lot_mat.set_shader_parameter("marking",Routes.color(region,2))
	build_land()
	build_hole()
	plant()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.size = 2.0
	add_child(camera)
	camera.current = true
	update_camera(1.0)

func solid(mesh: Mesh, parent: Node3D, at: Vector3, material: Material) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	obj.mesh = mesh
	obj.material_override = material
	obj.position = at
	parent.add_child(obj)
	return obj

func collision(parent: CollisionObject3D, size: Vector3, at: Vector3) -> CollisionShape3D:
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	collider.shape = box
	collider.position = at
	parent.add_child(collider)
	return collider

func build_land() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Routes.color(region,0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fff3d9")
	env.ambient_light_energy = 0.54
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-57,-32,0)
	sun.light_energy = 0.69
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 55
	add_child(sun)
	var land := PlaneMesh.new()
	land.size = Vector2.ONE * (extent*2+90)
	ground_mat.shader = preload("res://shaders/ground.gdshader")
	ground_mat.set_shader_parameter("soil",Routes.color(region,0))
	ground_mat.set_shader_parameter("ink",Routes.color(region,1))
	ground_mat.set_shader_parameter("gold",Routes.color(region,2))
	ground_mat.set_shader_parameter("extent",extent)
	ground_mat.set_shader_parameter("region",region)
	var terrain := load("res://assets/art/ground/%s.webp" % PropKit.THEMES[region]) as Texture2D
	ground_mat.set_shader_parameter("terrain",terrain)
	lot_mat.set_shader_parameter("terrain",terrain)
	ground_mat.set_shader_parameter("route",float(pack.layout))
	solid(land,self,Vector3.ZERO,ground_mat)
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	floor_body.collision_mask = 0
	add_child(floor_body)
	collision(floor_body,Vector3(land.size.x,0.50,land.size.y),Vector3(0,-0.25,0))
	# Outside the chalk boundary the landscape is scenery.
	for i in 52:
		var axis := rng.randf_range(-extent-6,extent+6)
		var outer := extent + rng.randf_range(2.8,7.0)
		var p := Vector3(axis,0,outer)
		match i%4:
			1: p = Vector3(-outer,0,axis)
			2: p = Vector3(axis,0,-outer)
			3: p = Vector3(outer,0,axis)
		var kinds := [[11,15,5],[9,19,6],[0,3,14],[14,15,14]]
		var deco := kit.illustration(region,kinds[region][i%3],rng.randf_range(1.3,2.4))
		deco.flip_h = rng.randf()>0.5
		deco.position += p
		add_child(deco)

func build_hole() -> void:
	add_child(hole)
	hole.add_child(pit)
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(3.5,3.5)
	pit_mat.shader = preload("res://shaders/pit.gdshader")
	solid(floor_mesh,pit,Vector3(0,-0.30,0),pit_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rim.collision_layer = 4
	rim.collision_mask = 0
	hole.add_child(rim)
	for i in RIM_SEGMENTS:
		var segment := ConvexPolygonShape3D.new()
		var collider := CollisionShape3D.new()
		collider.shape = segment
		rim.add_child(collider)
		rim_shapes.append(segment)
	pit_floor_collider.shape = pit_floor
	rim.add_child(pit_floor_collider)
	shape.height = 8.0
	sensor.collision_layer = 8
	sensor.collision_mask = 2
	var area_shape := CollisionShape3D.new()
	area_shape.shape = shape
	sensor.add_child(area_shape)
	hole.add_child(sensor)
	sensor.body_entered.connect(on_near)
	sensor.body_exited.connect(on_far)
	resize_pit()

func plant() -> void:
	var n: int = pack.columns
	shadows.transform_format = MultiMesh.TRANSFORM_3D
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE
	shadows.mesh = quad
	var counts: Array[int] = []
	for tier in BASE_COUNTS.size():
		counts.append(BASE_COUNTS[tier]+(n-8)*(1 if tier>=4 else BASE_COUNTS[tier]/12))
	shadows.instance_count = counts.reduce(func(a: int,b: int): return a+b,0)
	var shadow_field := MultiMeshInstance3D.new()
	shadow_field.multimesh = shadows
	shadow_mat.shader = preload("res://shaders/contact.gdshader")
	shadow_field.material_override = shadow_mat
	shadow_field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow_field)
	# Reserve the town first, then fit successively smaller objects around it.
	var occupied: Array[Vector3] = []
	var planted := 0
	var footprints: Array = []
	footprints.resize(counts.size())
	for tier in range(counts.size()-1,-1,-1):
		var choices: Array = PropKit.TIERS[region][tier]
		if region==3 and tier<PropKit.ORCHARD_HARVESTS[pack.harvest].size():
			choices = PropKit.ORCHARD_HARVESTS[pack.harvest][tier]
		var first := rng.randi_range(0,choices.size()-1)
		var phase := rng.randf_range(-PI,PI)
		footprints[tier] = []
		var groups: Array[int] = []
		var left := counts[tier]
		while left>0:
			var size := 1
			if tier<GROUPED_TIERS:
				size = mini(left,rng.randi_range(GROUP_SIZES[tier].x,GROUP_SIZES[tier].y))
			groups.append(size)
			left -= size
		for g in groups.size():
			# One kind per group, so a group reads as a planted row or a pile rather than a jumble.
			var kind: int = choices[(first+g)%choices.size()]
			var footprint := PropKit.footprint_of(PropKit.NAMES[region][kind],tier)
			var offsets := arrange(groups[g],footprint*3.3,tier)
			var reach := footprint
			for offset in offsets: reach = maxf(reach,offset.length()+footprint)
			var center := find_patch(tier,reach,g,groups.size(),phase,occupied)
			occupied.append(Vector3(center.x,reach,center.y))
			for offset in offsets:
				var pos := (center+offset).clamp(Vector2.ONE*(-extent+footprint),Vector2.ONE*(extent-footprint))
				var prop := FieldProp.new()
				prop.build(kit,region,kind,tier)
				prop.position = Vector3(pos.x,0.004,pos.y)
				prop.rotation.y = rng.randf_range(-PI,PI)
				prop.model.flip_h = cos(prop.rotation.y)<0.0
				prop.home = prop.position
				prop.gait = rng.randf()*TAU
				prop.shadow_index = planted
				planted += 1
				add_child(prop)
				if tier==6:
					var apron := PlaneMesh.new()
					apron.size = Vector2(2.8,2.9)*prop.footprint
					var lot := solid(apron,self,Vector3(pos.x,0.007,pos.y),lot_mat)
					lot.rotation.y = prop.rotation.y
					lot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if prop.alive: creatures.append(prop)
				update_shadow(prop)
				total += prop.clear_weight
				footprints[tier].append(prop.footprint)
	set_growth_rates(footprints)

# Each size pays out so that swallowing its UNLOCK_SHARES of volume carries the hole to where the next
# size's typical piece fits, however many pieces the clearing holds and however big they really are.
# The largest size keeps the rate of the one below it.
func set_growth_rates(footprints: Array) -> void:
	growth_rates.clear()
	size_marks.clear()
	for sizes: Array in footprints:
		sizes.sort()
		size_marks.append(sizes[sizes.size()/2] if sizes.size()>0 else 0.0)
	start_radius = maxf(START_RADIUS,size_marks[0]/0.9)
	radius = start_radius
	resize_pit()
	for tier in footprints.size():
		if tier+1>=footprints.size():
			growth_rates.append(growth_rates[tier-1])
			break
		var from: float = start_radius if tier==0 else size_marks[tier]/0.95
		var to: float = maxf(size_marks[tier+1]/0.95,from*1.15)
		var volume := 0.0
		for footprint: float in footprints[tier]: volume += pow(footprint,3)
		growth_rates.append((pow(to,3)-pow(from,3))/maxf(volume*UNLOCK_SHARES[tier],0.000001))

func arrange(count: int, spacing: float, tier: int) -> Array[Vector2]:
	var offsets: Array[Vector2] = []
	var pattern: int = Pattern.CLUMP if count<3 else LAYOUT_PATTERNS[pack.layout][rng.randi_range(0,3)]
	# The smallest pieces sometimes come as a plain scattered handful instead.
	if tier==0 and rng.randf()<0.2: pattern = Pattern.CLUMP
	match pattern:
		Pattern.GRID:
			var cols := ceili(sqrt(count*rng.randf_range(0.7,1.6)))
			var rows := ceili(float(count)/cols)
			for i in count:
				offsets.append(Vector2(i%cols-(cols-1)*0.5,i/cols-(rows-1)*0.5)*spacing)
		Pattern.ROW:
			var lines := 1 if count<9 else 2
			var per := ceili(float(count)/lines)
			for i in count:
				offsets.append(Vector2(i%per-(per-1)*0.5,(i/per-(lines-1)*0.5)*1.6)*spacing)
		Pattern.RING:
			var ring := maxf(spacing*count/TAU,spacing)
			for i in count:
				offsets.append(Vector2.from_angle(TAU*i/count)*ring)
		Pattern.ARC:
			var ring := spacing*count/(PI*0.85)
			for i in count:
				offsets.append(Vector2.from_angle(PI*0.85*(i/maxf(count-1,1.0)-0.5))*ring-Vector2(ring,0))
		Pattern.WAVE:
			for i in count:
				offsets.append(Vector2((i-(count-1)*0.5)*0.85,sin(i*0.9)*1.1)*spacing)
		_:
			# Sunflower packing: an even, round pile.
			for i in count:
				offsets.append(Vector2.from_angle(i*2.39996)*spacing*0.62*sqrt(i+0.5))
	var turn := rng.randf_range(-PI,PI)
	for i in count:
		offsets[i] = offsets[i].rotated(turn)+Vector2(rng.randf_range(-0.08,0.08),rng.randf_range(-0.08,0.08))*spacing
	return offsets

func find_patch(tier: int, footprint: float, index: int, count: int, phase: float, occupied: Array[Vector3]) -> Vector2:
	var angle := phase+TAU*index/count
	var best := Vector2.ZERO
	var best_gap := -INF
	for attempt in 32:
		var a := angle+rng.randf_range(-0.5,0.5)*minf(1.0,(attempt+1.0)*TAU/count)
		# Whole groups sit inside their band, which also keeps the hole's starting spot clear.
		var r := rng.randf_range(BAND_IN[tier]+footprint,maxf(BAND_OUT[tier],BAND_IN[tier]+footprint*2))
		# Keep a few groups of the first pickups close to where the hole starts.
		if tier==0 and index%4==0: r = BAND_IN[0]+footprint+rng.randf_range(0.0,0.4)
		var dir := Vector2.from_angle(a)
		match pack.layout:
			0: r *= 0.90+0.10*cos(3*a)
			1: dir /= maxf(absf(dir.x),absf(dir.y))
			2: a += r*0.065; dir = Vector2.from_angle(a)
			3: dir.x *= 0.76+0.22*absf(sin(2*a))
			4: dir.y *= 0.78+0.19*absf(cos(3*a))
		var pos := (dir*r).clamp(Vector2.ONE*(-extent+footprint),Vector2.ONE*(extent-footprint))
		var gap := INF
		for other in occupied:
			var safe_range := (other.y+footprint)*1.18
			gap = minf(gap,pos.distance_squared_to(Vector2(other.x,other.z))/(safe_range*safe_range))
		if gap>=1: return pos
		if gap>best_gap:
			best = pos
			best_gap = gap
	return best

func update_shadow(prop: FieldProp) -> void:
	var width := prop.footprint*2.18
	var pos := prop.position
	pos.y = minf(0.014,prop.footprint*0.04)
	pos += Vector3(width*0.10,0,width*0.04)
	shadows.set_instance_transform(prop.shadow_index,Transform3D(Basis.from_scale(Vector3(width,1,width*0.83)),pos))

func shape_rim() -> void:
	if is_equal_approx(rim_radius,radius): return
	rim_radius = radius
	var lip := radius*RIM_LIP
	for i in RIM_SEGMENTS:
		var corners := PackedVector3Array()
		for angle: float in [TAU*i/RIM_SEGMENTS,TAU*(i+1)/RIM_SEGMENTS]:
			for reach: float in [radius,radius*RIM_REACH]:
				var top := Vector3(cos(angle)*reach,0,sin(angle)*reach)
				corners.append(top)
				corners.append(top+Vector3.DOWN*lip)
		rim_shapes[i].points = corners
	pit_floor.size = Vector3(2.0,0.5,2.0)*radius*RIM_REACH
	pit_floor_collider.position.y = -radius*SHAFT_DEPTH

func on_near(body: Node3D) -> void:
	if body is FieldProp and not body.falling and not near.has(body):
		near.append(body)

func on_far(body: Node3D) -> void:
	if body is FieldProp:
		near.erase(body)
		if not body.falling and is_instance_valid(body):
			body.settle.call_deferred()

func resize_pit() -> void:
	pit.scale = Vector3(radius,minf(radius,1.0),radius)
	shape_rim()
	# Keep the starter pull generous, then let the extra reach beyond the rim level off.
	suction_scale = 1.0 / (1.0 + maxf(radius-0.23,0.0)/1.4)
	shape.radius = radius + radius*suction_scale*(2.1 if magnet_left>0 else 0.85)
	ground_mat.set_shader_parameter("radius",radius)
	shadow_mat.set_shader_parameter("radius",radius)
	lot_mat.set_shader_parameter("radius",radius)

func stop_input() -> void:
	pointer = -1
	drag = Vector2.ZERO

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not event.pressed and event.index == pointer:
		stop_input()

func _unhandled_input(event: InputEvent) -> void:
	if ending: return
	if event is InputEventScreenTouch:
		if event.pressed and pointer == -1:
			pointer = event.index
			anchor = event.position
		elif not event.pressed and event.index == pointer:
			stop_input()
	elif event is InputEventScreenDrag and pointer == event.index:
		drag = ((event.position-anchor)/66.0).limit_length(1)

func _physics_process(dt: float) -> void:
	if ending: return
	var keys := Vector2(
		int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
		int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	var dir := drag if pointer!=-1 else keys.limit_length(1)
	if not started_moving and dir.length_squared()>0.005:
		started_moving = true
		speed_left = speed_charges*Journal.BOOST_SECONDS
		magnet_left = magnet_charges*Journal.BOOST_SECONDS
		resize_pit()
		steered.emit()
	roam_time += dt
	for animal in creatures:
		if not animal.falling and animal.home.distance_squared_to(hole.position)<camera.size*camera.size*1.6:
			animal.roam(roam_time,dt,hole.position)
			update_shadow(animal)
	if not started_moving: return
	since_swallow += dt
	new_size_left = maxf(0,new_size_left-dt)
	guide_left -= dt
	if since_swallow>=1.6 and guide_left<=0:
		guide_left = 0.35
		guide_text = find_food()
	var speed := (0.54 + sqrt(radius)*2.6 + radius*0.62) * (1.5 if speed_left>0 else 1.0)
	var pos := hole.position + Vector3(dir.x,0,dir.y)*speed*dt
	var limit := extent-radius
	var moved_to := Vector3(clampf(pos.x,-limit,limit),0,clampf(pos.z,-limit,limit))
	hole_velocity = (moved_to-hole.position)/dt
	hole.position = moved_to
	ground_mat.set_shader_parameter("center",Vector2(hole.position.x,hole.position.z))
	shadow_mat.set_shader_parameter("center",Vector2(hole.position.x,hole.position.z))
	lot_mat.set_shader_parameter("center",Vector2(hole.position.x,hole.position.z))
	pulse = move_toward(pulse,0,dt*3.5)
	ground_mat.set_shader_parameter("pulse",pulse)
	pit_mat.set_shader_parameter("pulse",pulse)
	var had_magnet := magnet_left>0
	magnet_left = maxf(0,magnet_left-dt)
	speed_left = maxf(0,speed_left-dt)
	if had_magnet and magnet_left==0: resize_pit()
	combo_left -= dt
	var rim_outer := radius*RIM_REACH
	for prop in near:
		if prop.falling: continue
		update_shadow(prop)
		var pull := hole.position-prop.position
		pull.y = 0
		var dist := pull.length()
		if dist-prop.span>=shape.radius:
			prop.settle()
			continue
		if prop.freeze: prop.loosen()
		# Stand on the collar around the hole while it covers the whole prop, otherwise on open ground.
		var mask := FieldProp.RIM_MASK if dist+prop.span*1.5<rim_outer else FieldProp.GROUND_MASK
		if prop.collision_mask!=mask: prop.collision_mask = mask
		var low := prop.centroid()
		var over_opening := Vector2(low.x-hole.position.x,low.z-hole.position.z).length()<radius
		# A prop that fits goes in the moment its centre of gravity is over the opening, as it would in life.
		# Wider props must tip and work their way in.
		var committed := over_opening and prop.girth<radius*0.95
		if committed or low.y < -prop.girth*0.6:
			prop.drop(hole.position)
			shadows.set_instance_transform(prop.shadow_index,Transform3D(Basis.IDENTITY,Vector3(0,-30,0)))
			falling.append(prop)
			continue
		var falloff_start := lerpf(radius,shape.radius,0.8*suction_scale)
		var falloff := 1.0-smoothstep(falloff_start,shape.radius,dist)
		var acceleration := lerpf(22.0,34.0,suction_scale) if magnet_left>0 else lerpf(12.0,18.0,suction_scale)
		# Props wider than the hole barely slide; they tip in and wedge on the rim under gravity.
		var rim_load := smoothstep(0.30,0.75,prop.girth/radius)*smoothstep(0.10,1.38,prop.girth)
		var traction := 1.0-rim_load*(0.5 if magnet_left>0 else 0.85)
		var suck := pull.normalized()*acceleration*falloff*traction
		# Over the opening, the draft carries a prop that fits along with the hole instead of letting the lip
		# catch it. One too wide stays wedged where it is, so the hole can drive off and leave it.
		if over_opening:
			var fits := prop.girth<radius*0.95
			if fits:
				var lag := hole_velocity-prop.linear_velocity
				suck += Vector3(lag.x,0,lag.z)*14.0
			suck += Vector3.DOWN*acceleration
			# A prop that fits end-on but lies across the opening gets tipped end-first, the way a draft
			# from below would. Upright ones already drop straight through.
			var up := prop.global_basis.y
			if fits and absf(up.y)<0.5:
				var end_down := Vector3.DOWN if up.dot(pull)>=0.0 else Vector3.UP
				prop.apply_torque(up.cross(end_down)*prop.mass*prop.height*prop.height*8.0)
		prop.apply_central_force(suck*prop.mass)
		prop.follow_tilt()
	for i in range(falling.size()-1,-1,-1):
		var prop := falling[i]
		if prop.sink(hole.position):
			falling.remove_at(i)
			consume(prop)
		else:
			prop.follow_tilt()
	seconds = maxf(0,seconds-dt)
	update_camera(1.0-exp(-dt*7))
	if seconds<=0 or eaten>=total:
		ending = true
		finished.emit()

func consume(prop: FieldProp) -> void:
	if prop.counted: return
	prop.counted = true
	near.erase(prop)
	if prop.alive: creatures.erase(prop)
	eaten += prop.clear_weight
	elapsed_volume += prop.volume*growth_rates[prop.tier]
	radius = pow(pow(start_radius,3)+elapsed_volume,1.0/3.0)
	since_swallow = 0.0
	guide_text = ""
	while fitting_tier+1 < size_marks.size() and size_marks[fitting_tier+1] < radius*0.95:
		fitting_tier += 1
		new_size_left = 2.3
	pulse = 1.0
	combo = mini(5,combo+1) if combo_left>0 else 1
	combo_left = 0.6
	max_combo = maxi(combo,max_combo)
	resize_pit()
	var gain := prop.points*combo
	score += gain
	collected.emit(gain,combo,prop.specimen if prop.tier==6 else "",prop.tier>=4)
	prop.queue_free()

func find_food() -> String:
	var closest: FieldProp
	var best := INF
	for child in get_children():
		var prop := child as FieldProp
		if not prop or prop.falling or prop.girth>=radius*0.95: continue
		var dist := hole.position.distance_squared_to(prop.position)
		if dist<best:
			best = dist
			closest = prop
	if not closest: return ""
	var delta := closest.position-hole.position
	var octant := posmod(roundi(atan2(delta.z,delta.x)/(PI/4)),8)
	var arrow: String = ["→","↘","↓","↙","←","↖","↑","↗"][octant]
	return "%s  %s" % [arrow,closest.specimen]

func update_camera(blend: float) -> void:
	camera_center = camera_center.lerp(hole.position,blend)
	camera.size = lerpf(camera.size,0.32+radius*5.2,blend)
	camera.position = camera_center+Vector3(0,1.10,1.16)*maxf(4.0,camera.size)
	camera.look_at(camera_center)
