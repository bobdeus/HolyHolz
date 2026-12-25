extends SceneTree

# godot --headless --path . --script res://tools/make_orchard_models.gd
# Follow with --import and tools/bake_hulls.gd. Each prop is one opaque, vertex-coloured surface.
const OUT := "res://assets/models/custom/"
const IRON := Color("374351")
const DARK := Color("252c37")
const STEEL := Color("788692")
const CREAM := Color("ffe4ad")
const GOLD := Color("ffb039")
const WOOD := Color("ad5c32")
const OAK := Color("e5974b")
const BARK := Color("653827")
const LEAF := Color("78a839")
const AXLE := Basis(Vector3.BACK,Vector3.RIGHT,Vector3.UP)

var surface: SurfaceTool
var triangles: int

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for build: Callable in [orchard_tractor,cider_mill,apricot,gooseberry]:
		surface = SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		triangles = 0
		build.call()
		var model_name := String(build.get_method()).replace("_","-")
		var result := save_model(model_name)
		if result != OK:
			push_error("Cannot export %s (%d triangles): %s" % [model_name,triangles,error_string(result)])
			quit(1)
			return
		print("%s: %d triangles" % [model_name,triangles])
	quit()

func save_model(model_name: String) -> Error:
	if triangles == 0 or triangles > 5000: return ERR_PARAMETER_RANGE_ERROR
	surface.index()
	var mesh := surface.commit()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 0.44 if model_name=="gooseberry" else 0.78
	mesh.surface_set_material(0,paint)
	var root := Node3D.new()
	root.name = model_name
	var model := MeshInstance3D.new()
	model.name = "Body"
	model.mesh = mesh
	var box := mesh.get_aabb()
	model.position = -Vector3(box.get_center().x,box.position.y,box.get_center().z)
	root.add_child(model)
	model.owner = root
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var result := document.append_from_scene(root,state)
	if result == OK: result = document.write_to_filesystem(state,OUT+model_name+".glb")
	root.free()
	return result

func vertex(p: Vector3, normal: Vector3, color: Color) -> void:
	surface.set_normal(normal)
	surface.set_color(color.srgb_to_linear())
	surface.add_vertex(p)

# Specify faces counterclockwise from outside. Godot's front faces wind clockwise.
func tri(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	var normal := (b-a).cross(c-a).normalized()
	if normal == Vector3.ZERO: return
	vertex(a,normal,color)
	vertex(c,normal,color)
	vertex(b,normal,color)
	triangles += 1

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	tri(a,b,c,color)
	tri(a,c,d,color)

# Join two convex outlines with their shared axis running from back to front.
func prism(back: Array, front: Array, color: Color) -> void:
	for i in range(1,front.size()-1):
		tri(front[0],front[i],front[i+1],color)
		tri(back[0],back[i+1],back[i],color)
	for i in front.size():
		quad(back[i-1],back[i],front[i],front[i-1],color)

func block(center: Vector3, size: Vector3, color: Color, basis := Basis.IDENTITY) -> void:
	var x := basis.x*size.x*0.5
	var y := basis.y*size.y*0.5
	var z := basis.z*size.z*0.5
	prism([center-x-y-z,center+x-y-z,center+x+y-z,center-x+y-z],
		[center-x-y+z,center+x-y+z,center+x+y+z,center-x+y+z],color)

func beam(a: Vector3, b: Vector3, width: float, depth: float, color: Color) -> void:
	var along := (b-a).normalized()
	var normal := Vector3.BACK if absf(along.z)<0.99 else Vector3.UP
	var across := along.cross(normal).normalized()
	block((a+b)*0.5,Vector3(width,a.distance_to(b),depth),color,Basis(across,along,across.cross(along)))

# Turn a (radius, height) profile around local Y, with one colour per band.
func lathe(at: Vector3, profile: Array, colors: Array, sides: int, basis := Basis.IDENTITY) -> void:
	for i in sides:
		var a := TAU*i/sides
		var b := TAU*(i+1)/sides
		var u := basis.x*sin(a)+basis.z*cos(a)
		var v := basis.x*sin(b)+basis.z*cos(b)
		for j in range(1,profile.size()):
			var p: Vector2 = profile[j-1]
			var q: Vector2 = profile[j]
			var color: Color = colors[(j-1)%colors.size()]
			quad(at+u*p.x+basis.y*p.y,at+v*p.x+basis.y*p.y,
				at+v*q.x+basis.y*q.y,at+u*q.x+basis.y*q.y,color)

func rod(a: Vector3, b: Vector3, radius: float, color: Color, sides := 8, tip := -1.0) -> void:
	var along := (b-a).normalized()
	var x := along.cross(Vector3.BACK if absf(along.z)<0.99 else Vector3.UP).normalized()
	var h := a.distance_to(b)
	lathe(a,[Vector2.ZERO,Vector2(radius,0),Vector2(radius if tip<0 else tip,h),Vector2(0,h)],
		[color],sides,Basis(x,along,x.cross(along)))

func hoop(center: Vector3, radius: float, thickness: float, color: Color, basis := Basis.IDENTITY, sides := 12) -> void:
	var r := thickness*0.5
	lathe(center,[Vector2(radius-r,-r),Vector2(radius+r,-r),Vector2(radius+r,r),
		Vector2(radius-r,r),Vector2(radius-r,-r)],[color],sides,basis)

const TEAL := Color("20968a")
const JADE := Color("32b59d")
const DEEP := Color("14635e")
const RUBBER := Color("2b2b36")
const TREAD := Color("3b3c47")

func wheel(center: Vector3, radius: float, side: int, rear: bool) -> void:
	var orientation := Basis(AXLE.x*side,AXLE.y*side,AXLE.z)
	var w := radius*(0.29 if rear else 0.33)
	var n := 18 if rear else 14
	lathe(center,[Vector2(0,-w*0.75),Vector2(radius*0.52,-w*0.75),Vector2(radius*0.73,-w),
		Vector2(radius*0.89,-w*0.79),Vector2(radius*0.94,-w*0.54),Vector2(radius*0.94,w*0.54),
		Vector2(radius*0.89,w*0.8),Vector2(radius*0.74,w),Vector2(radius*0.53,w),
		Vector2(radius*0.49,w*0.85),Vector2(radius*0.43,w*0.85),Vector2(radius*0.39,w*0.62),
		Vector2(0,w*0.62)],[IRON,RUBBER,RUBBER,RUBBER,RUBBER,RUBBER,RUBBER,RUBBER,
			DARK,CREAM,Color("e0902c"),GOLD],n,orientation)
	# Each pair of lugs sweeps back from the crown to the sidewall.
	var lugs := 14 if rear else 10
	for i in lugs:
		var angle := TAU*i/lugs
		for hand: int in [-1,1]:
			var inner := []
			var outer := []
			for p: Vector2 in [Vector2(-0.09,0.0),Vector2(0.09,0.0),Vector2(-0.08,0.86),Vector2(-0.26,0.86)]:
				var direction := Vector3(0,cos(angle+p.x),sin(angle+p.x))
				var base := center+Vector3.RIGHT*hand*w*p.y
				inner.append(base+direction*radius*0.85)
				outer.append(base+direction*radius*(1.0-0.045*p.y))
			if hand < 0:
				inner.reverse()
				outer.reverse()
			prism(inner,outer,TREAD)
	var axis := Vector3.RIGHT*side
	rod(center+axis*w*0.55,center+axis*w*1.03,radius*0.23,Color("d97528"),10,radius*0.19)
	rod(center+axis*w,center+axis*w*1.12,radius*0.13,GOLD,10)
	for i in 5:
		var bolt := center+axis*w*0.61+Vector3(0,cos(TAU*i/5),sin(TAU*i/5))*radius*0.304
		rod(bolt,bolt+axis*0.036,0.037*radius,IRON,5)

func fender(side: int) -> void:
	var center := Vector3(0.76*side,0.82,-1.03)
	block(Vector3(0.446*side,1.31,-1.03),Vector3(0.104,0.72,1.0),DEEP)
	var offsets := [Vector2(-0.99,-0.10),Vector2(-0.86,0.51),Vector2(-0.54,0.85),
		Vector2(-0.27,0.94),Vector2(0.33,0.94),Vector2(0.69,0.69),Vector2(0.91,0.24)]
	var low := []
	var high := []
	for p: Vector2 in offsets:
		var a := center+Vector3(0,p.y,p.x)
		var b := a+Vector3(0,p.y,p.x).normalized()*0.07
		low.append([a-Vector3.RIGHT*0.31,a+Vector3.RIGHT*0.31])
		high.append([b-Vector3.RIGHT*0.31,b+Vector3.RIGHT*0.31])
	for i in range(1,low.size()):
		prism([low[i-1][0],low[i-1][1],high[i-1][1],high[i-1][0]],
			[low[i][0],low[i][1],high[i][1],high[i][0]],TEAL)
	block(center+Vector3(0,0.42,-0.914),Vector3(0.26,0.16,0.10),DARK)
	block(center+Vector3(0,0.42,-0.97),Vector3(0.19,0.10,0.04),Color("fa4936"))

func hood_section(z: float, half: float, top: float) -> Array:
	return [Vector3(-half,0.82,z),Vector3(half,0.82,z),Vector3(half,top-0.16,z),
		Vector3(half-0.056,top-0.055,z),Vector3(half-0.17,top,z),
		Vector3(-half+0.17,top,z),Vector3(-half+0.056,top-0.055,z),Vector3(-half,top-0.16,z)]

func orchard_tractor() -> void:
	# Differential, gearbox, footwell and drawbar.
	rod(Vector3(-0.8,0.82,-1.03),Vector3(0.8,0.82,-1.03),0.22,IRON)
	rod(Vector3(-0.8,0.50,1.21),Vector3(0.8,0.50,1.21),0.107,IRON)
	block(Vector3(0,0.65,0.13),Vector3(0.72,0.38,3.08),DEEP)
	block(Vector3(0,0.82,-0.64),Vector3(1.06,0.13,1.69),IRON)
	block(Vector3(0,0.52,-1.61),Vector3(0.2,0.12,0.65),DARK)
	rod(Vector3(0,0.48,-1.82),Vector3(0,0.66,-1.82),0.07,STEEL)
	block(Vector3(0,1.01,-1.06),Vector3(0.87,0.3,1.04),TEAL)
	prism(hood_section(0.03,0.48,1.68),hood_section(1.72,0.45,1.56),JADE)
	block(Vector3(0,0.61,1.84),Vector3(1.08,0.24,0.28),IRON)
	block(Vector3(0,0.62,1.994),Vector3(0.74,0.12,0.04),STEEL)
	block(Vector3(0,1.14,1.736),Vector3(0.78,0.63,0.055),CREAM)
	block(Vector3(0,1.14,1.772),Vector3(0.68,0.55,0.036),DARK)
	for i in range(-3,4):
		block(Vector3(i*0.087,1.145,1.797),Vector3(0.034,0.475,0.024),STEEL)
	for side in [-1,1]:
		wheel(Vector3(0.76*side,0.82,-1.03),0.82,side,true)
		wheel(Vector3(0.76*side,0.50,1.21),0.50,side,false)
		fender(side)
		var trim := Basis(Vector3.UP,-0.018*side)*Basis(Vector3.RIGHT,0.071)
		block(Vector3(side*0.466,1.382,0.875),Vector3(0.026,0.085,1.66),CREAM,trim)
		block(Vector3(side*0.47,1.296,0.875),Vector3(0.023,0.05,1.66),GOLD,trim)
		for i in 5:
			block(Vector3(side*(0.47-i*0.002),1.09,0.78+i*0.12),Vector3(0.032,0.25,0.06),DEEP,Basis(Vector3.RIGHT,-0.18))
		var lamp := Vector3(0.467*side,1.385,1.49)
		rod(lamp,lamp+Vector3.BACK*0.22,0.145,TEAL,10)
		rod(lamp+Vector3.BACK*0.21,lamp+Vector3.BACK*0.26,0.119,Color("fff1bc"),10,0.10)
		block(Vector3(side*0.49,0.63,0.2),Vector3(0.08,0.42,0.29),DARK)
		block(Vector3(side*0.64,0.46,0.2),Vector3(0.43,0.085,0.41),STEEL)
		block(Vector3(side*0.59,0.83,0.2),Vector3(0.34,0.085,0.48),TEAL)
		# Rollover protection with amber marker lamps.
		block(Vector3(side*0.407,1.86,-1.336),Vector3(0.114,1.68,0.141),IRON)
		block(Vector3(side*0.407,2.48,-1.336),Vector3(0.127,0.10,0.152),GOLD)
	block(Vector3(0,2.71,-1.336),Vector3(0.928,0.134,0.141),IRON)
	# Seat, column and three-spoke wheel.
	rod(Vector3(0,1.12,-0.865),Vector3(0,1.34,-0.865),0.165,IRON)
	block(Vector3(0,1.34,-0.847),Vector3(0.63,0.145,0.61),Color("693b2d"))
	block(Vector3(0,1.586,-1.111),Vector3(0.61,0.51,0.15),Color("904d2f"),Basis(Vector3.RIGHT,-0.22))
	var hub := Vector3(0,1.63,-0.31)
	var steering := Basis(Vector3.RIGHT,-0.57)
	rod(Vector3(0,1.15,0.09),hub,0.052,IRON)
	hoop(hub,0.244,0.045,DARK,steering)
	for i in 3:
		rod(hub,hub+steering*Vector3(sin(TAU*i/3),0,cos(TAU*i/3))*0.24,0.019,STEEL,5)
	rod(hub-steering.y*0.036,hub+steering.y*0.04,0.068,DARK)
	# Exhaust and mushroom air intake.
	var foot := Vector3(-0.278,1.545,0.54)
	rod(foot,foot+Vector3.UP*0.88,0.057,DARK)
	rod(foot+Vector3.UP*0.17,foot+Vector3.UP*0.655,0.1,IRON,10)
	rod(foot+Vector3.UP*0.84,foot+Vector3(0,0.97,-0.13),0.059,DARK)
	rod(Vector3(0.18,1.573,0.96),Vector3(0.18,1.84,0.96),0.066,IRON)
	rod(Vector3(0.18,1.82,0.96),Vector3(0.18,1.9,0.96),0.122,STEEL,10,0.086)

const RED := Color("c74a3c")
const RED_TRIM := Color("e16147")
const CLARET := Color("8f3530")
const SLATE := Color("39485c")
const ROOF := Color("465b72")
const STONE := Color("908883")
const GLASS := Color("59939c")

func gable(z: float) -> Array:
	return [Vector3(-3.55,0.32,z),Vector3(3.55,0.32,z),Vector3(3.55,4.1,z),
		Vector3(0,6.55,z),Vector3(-3.55,4.1,z)]

func window(at: Vector3, angle: float) -> void:
	var frame := Basis(Vector3.UP,angle)
	block(at,Vector3(1.33,1.53,0.14),CLARET,frame)
	block(at+frame.z*0.09,Vector3(1.2,1.4,0.14),CREAM,frame)
	block(at+frame.z*0.18,Vector3(0.99,1.18,0.08),GLASS,frame)
	block(at+frame.z*0.234,Vector3(0.07,1.22,0.046),CREAM,frame)
	block(at+frame.z*0.234,Vector3(1.04,0.07,0.047),CREAM,frame)
	block(at+frame.z*0.16-Vector3.UP*0.72,Vector3(1.44,0.13,0.36),OAK,frame)

func roof_slope(peak: Vector3, edge: Vector3, length: float, rows: int) -> void:
	var down := edge-peak
	var face := Basis(Vector3.BACK,Vector3.UP,Vector3.LEFT)
	face = Basis(Vector3.BACK,atan(down.y/down.x))*face
	block((edge+peak)*0.5,Vector3(length,0.23,down.length()),SLATE,face)
	for i in rows:
		var at := peak+down*(i+0.5)/rows+face.y*0.143
		var color := ROOF if i%2==0 else Color("42556d")
		block(at,Vector3(length+0.02,0.10,down.length()/rows-0.025),color,face)
	for side in [-1,1]:
		block((edge+peak)*0.5+Vector3.BACK*side*length*0.5,Vector3(0.16,0.31,down.length()+0.04),CREAM,face)
	block(edge-Vector3.UP*0.03,Vector3(0.18,0.29,length+0.17),BARK)

func cupola() -> void:
	var foot := Vector3(0,6.42,0.74)
	block(foot,Vector3(1.48,1.27,1.48),RED)
	block(foot+Vector3.UP*0.52,Vector3(1.66,0.19,1.66),CREAM)
	block(foot+Vector3.UP*1.06,Vector3(1.27,1.0,1.27),SLATE)
	for i in 4:
		var rot := Basis(Vector3.UP,i*PI/2)
		block(foot+rot*Vector3(0.589,1.05,0.589),Vector3(0.18,1.03,0.18),CREAM)
		for j in 3:
			block(foot+rot*Vector3(0,0.78+j*0.22,0.67),Vector3(1.01,0.095,0.145),STEEL,rot)
	block(foot+Vector3.UP*1.54,Vector3(1.84,0.18,1.84),SLATE)
	lathe(foot,[Vector2(1.30,1.62),Vector2(0,2.45)],[ROOF],4,Basis(Vector3.UP,PI/4))
	rod(foot+Vector3.UP*2.27,foot+Vector3.UP*2.71,0.095,GOLD)

func barn_doors() -> void:
	block(Vector3(0,1.61,4.50),Vector3(3.21,3.22,0.19),BARK)
	for i in 10:
		block(Vector3((i-4.5)*0.294,1.52,4.61),Vector3(0.279,2.94,0.10),WOOD if i%2 else Color("b96939"))
	for s in [-1,1]:
		block(Vector3(s*1.58,1.61,4.68),Vector3(0.2,3.22,0.24),CREAM)
		block(Vector3(s*0.068,1.54,4.69),Vector3(0.112,3.02,0.115),OAK)
		for y in [0.22,2.87]:
			block(Vector3(s*0.8,y,4.69),Vector3(1.36,0.17,0.12),OAK)
		beam(Vector3(s*0.123,0.27,4.69),Vector3(s*1.446,2.84,4.69),0.16,0.108,OAK)
		block(Vector3(s*0.19,1.48,4.74),Vector3(0.11,0.35,0.13),IRON)
		for y in [0.42,2.67]:
			block(Vector3(s*1.27,y,4.785),Vector3(0.47,0.121,0.086),IRON)
	block(Vector3(0,3.22,4.68),Vector3(3.58,0.27,0.28),CREAM)
	block(Vector3(0,3.49,4.76),Vector3(3.89,0.17,0.89),SLATE,Basis(Vector3.RIGHT,0.17))
	# Painted apple roundel on the front gable.
	var p := Vector3(0,5.02,4.54)
	rod(p,p+Vector3.BACK*0.19,0.93,BARK,16)
	rod(p+Vector3.BACK*0.19,p+Vector3.BACK*0.23,0.822,CREAM,16)
	for s in [-1,1]:
		var lobe := p+Vector3(0.177*s,-0.129,0.22)
		rod(lobe,lobe+Vector3.BACK*0.068,0.392,Color("e84327"),10)
	beam(p+Vector3(0,0.14,0.3),p+Vector3(-0.12,0.59,0.3),0.083,0.06,BARK)
	var leaf := p+Vector3(0.02,0.35,0.29)
	prism([leaf,leaf+Vector3(0.25,-0.02,0),leaf+Vector3(0.435,0.20,0),leaf+Vector3(0.16,0.21,0)],
		[leaf+Vector3(0,0,0.06),leaf+Vector3(0.25,-0.02,0.06),leaf+Vector3(0.435,0.20,0.06),leaf+Vector3(0.16,0.21,0.06)],LEAF)

func cask(at: Vector3) -> void:
	lathe(at,[Vector2.ZERO,Vector2(0.46,0),Vector2(0.51,0.14),Vector2(0.535,0.24),
		Vector2(0.57,0.6),Vector2(0.57,0.7),Vector2(0.535,1.06),Vector2(0.51,1.16),
		Vector2(0.46,1.30),Vector2(0.39,1.30),Vector2(0.39,1.24),Vector2(0,1.24)],
		[BARK,WOOD,IRON,OAK,IRON,OAK,IRON,WOOD,OAK,BARK,Color("d78544")],10)
	rod(at+Vector3(0.18,1.23,0),at+Vector3(0.18,1.29,0),0.077,BARK,6)

func screw_press(at: Vector3) -> void:
	for s in [-1,1]:
		block(at+Vector3(s*0.84,0.095,0),Vector3(0.35,0.19,1.42),BARK)
		block(at+Vector3(s*0.84,1.173,0),Vector3(0.203,2.31,0.29),WOOD)
	block(at+Vector3.UP*2.24,Vector3(2.16,0.3,0.4),OAK)
	block(at+Vector3.UP*0.34,Vector3(1.96,0.16,1.48),WOOD)
	rod(at+Vector3.UP*0.405,at+Vector3.UP*0.53,0.72,IRON,12)
	rod(at+Vector3.UP*0.51,at+Vector3.UP*1.44,0.59,BARK,12)
	for i in 14:
		var rot := Basis(Vector3.UP,TAU*i/14)
		block(at+rot*Vector3(0,0.982,0.593),Vector3(0.249,0.94,0.06),OAK,rot)
	for h in [0.69,1.27]:
		hoop(at+Vector3.UP*h,0.633,0.085,IRON,Basis.IDENTITY,14)
	rod(at+Vector3.UP*1.43,at+Vector3.UP*1.57,0.49,WOOD,12)
	rod(at+Vector3.UP*1.55,at+Vector3.UP*2.72,0.109,IRON)
	for i in 4:
		rod(at+Vector3.UP*(1.64+i*0.112),at+Vector3.UP*(1.69+i*0.112),0.143,STEEL)
	block(at+Vector3.UP*2.25,Vector3(0.41,0.41,0.43),IRON)
	hoop(at+Vector3.UP*2.65,0.64,0.098,IRON)
	for i in 2:
		block(at+Vector3.UP*2.65,Vector3(1.24,0.07,0.08),IRON,Basis(Vector3.UP,PI*i*0.5))
	rod(at+Vector3(0,2.65,0.64),at+Vector3(0,2.94,0.64),0.083,OAK)

func apple_bin(at: Vector3) -> void:
	block(at+Vector3.UP*0.34,Vector3(1.73,0.65,1.26),BARK)
	for s in [-1,1]:
		for i in 3:
			block(at+Vector3(s*0.87,0.15+i*0.256,0),Vector3(0.065,0.205,1.35),OAK)
			block(at+Vector3(0,0.15+i*0.256,s*0.64),Vector3(1.79,0.205,0.07),OAK)
		for t in [-1,1]:
			block(at+Vector3(s*0.826,0.401,t*0.626),Vector3(0.18,0.8,0.18),WOOD)
	for i in 4:
		for j in 3:
			var fruit := at+Vector3((i-1.5)*0.386,0.754+0.055*sin(i*4+j),(j-1)*0.386)
			var color := Color("dd3c25") if (i+j)%3 else Color("fd762d")
			lathe(fruit,[Vector2(0,-0.14),Vector2(0.19,-0.01),Vector2(0.151,0.123),Vector2(0,0.173)],[color],5)

func cider_mill() -> void:
	prism(gable(-4.45),gable(4.45),RED)
	block(Vector3(0,0.23,0),Vector3(7.3,0.46,9.04),STONE)
	for s: int in [-1,1]:
		var end := s*4.48
		for i in range(-8,9):
			var height := 6.0-absf(i*0.411)*0.69
			block(Vector3(i*0.411,height*0.5+0.47,end),Vector3(0.072,height,0.085),RED_TRIM)
		for t: int in [-1,1]:
			block(Vector3(t*3.49,2.26,end),Vector3(0.21,3.75,0.24),CREAM)
			window(Vector3(t*2.49,2.13,end+s*0.04),0 if s>0 else PI)
		block(Vector3(0,4.03,end),Vector3(7.04,0.17,0.23),CREAM)
		roof_slope(Vector3(0,6.65,0),Vector3(s*4.05,3.855,0),9.73,7)
	for z in [-2.90,0,2.90]:
		window(Vector3(-3.59,2.11,z),-PI/2)
	window(Vector3(0,2.11,-4.53),PI)
	for i in 19:
		block(Vector3(-3.57,2.22,(i-9)*0.451),Vector3(0.09,3.52,0.09),RED_TRIM)
	block(Vector3(0,6.806,0),Vector3(0.39,0.196,9.95),SLATE)
	cupola()
	var chimney := Vector3(2.15,5.98,-2.43)
	block(chimney,Vector3(0.79,2.74,0.84),CLARET)
	block(chimney+Vector3.UP*1.22,Vector3(0.98,0.22,1.04),RED_TRIM)
	block(chimney+Vector3.UP*1.41,Vector3(1.03,0.17,1.09),STONE)
	block(chimney+Vector3.UP*1.501,Vector3(0.64,0.044,0.68),DARK)
	# Lean-to bottling room.
	block(Vector3(4.97,0.22,-0.36),Vector3(3.06,0.44,7.30),STONE)
	block(Vector3(4.97,1.52,-0.36),Vector3(2.91,2.34,7.18),CLARET)
	prism([Vector3(3.53,2.59,-3.95),Vector3(6.426,2.59,-3.95),Vector3(3.53,3.68,-3.95)],
		[Vector3(3.53,2.59,3.23),Vector3(6.426,2.59,3.23),Vector3(3.53,3.68,3.23)],CLARET)
	for z in [-3.92,-0.36,3.2]:
		block(Vector3(6.415,1.56,z),Vector3(0.19,2.34,0.19),CREAM)
	for z in [-2.16,1.44]:
		window(Vector3(6.45,1.544,z),PI/2)
	window(Vector3(5.04,1.63,3.25),0)
	roof_slope(Vector3(3.48,3.81,-0.36),Vector3(6.89,2.644,-0.36),7.91,4)
	barn_doors()
	screw_press(Vector3(-2.65,0,5.57))
	cask(Vector3(2.33,0,5.25))
	cask(Vector3(3.51,0,5.19))
	cask(Vector3(2.94,0,6.203))
	apple_bin(Vector3(5.24,0,4.27))

# Smooth normals across the fruit skin, including the wrap at the last meridian.
func skin(rings: Array, colors: Array, axis: Vector3) -> void:
	var steps: int = rings[0].size()
	var normals := []
	var last := rings.size()-1
	for j in rings.size():
		var row := PackedVector3Array()
		for i in steps:
			var n := axis if j==last else -axis
			if j>0 and j<last:
				var tangent: Vector3 = rings[j][(i+1)%steps]-rings[j][i-1]
				var up: Vector3 = rings[j+1][i]-rings[j-1][i]
				n = tangent.cross(up).normalized()
			row.append(n)
		normals.append(row)
	for j in last:
		for i in steps:
			if j>0:
				vertex(rings[j][i-1],normals[j][i-1],colors[j][i-1])
				vertex(rings[j+1][i],normals[j+1][i],colors[j+1][i])
				vertex(rings[j][i],normals[j][i],colors[j][i])
				triangles += 1
			if j+1<last:
				vertex(rings[j][i-1],normals[j][i-1],colors[j][i-1])
				vertex(rings[j+1][i-1],normals[j+1][i-1],colors[j+1][i-1])
				vertex(rings[j+1][i],normals[j+1][i],colors[j+1][i])
				triangles += 1

func apricot() -> void:
	# Uneven cheeks, a pinched suture, and a hollow under the stalk.
	var profile := [Vector2(0,-0.971),Vector2(0.21,-0.941),Vector2(0.478,-0.839),
		Vector2(0.71,-0.682),Vector2(0.891,-0.441),Vector2(0.985,-0.165),Vector2(1.005,0.124),
		Vector2(0.968,0.401),Vector2(0.862,0.658),Vector2(0.669,0.856),Vector2(0.43,0.975),
		Vector2(0.242,0.948),Vector2(0.121,0.862),Vector2(0,0.79)]
	var rings := []
	var colors := []
	for p: Vector2 in profile:
		var row := PackedVector3Array()
		var paint := PackedColorArray()
		# Pack extra meridians around the seam so it reads even in silhouette.
		for degrees: float in [-164,-144,-124,-104,-84,-64,-44,-26,-13,-6,-2,0,2,6,13,26,44,64,84,104,124,144,164,180]:
			var a := deg_to_rad(degrees)
			var crease := exp(-absf(degrees)*0.24)
			var twist := a+0.136+0.09*p.y
			var r := p.x*(1.0-0.084*crease-0.029*pow(maxf(0,-cos(a)),12))
			var x := r*sin(twist)+0.039*p.y
			var y := p.y+p.x*(sin(a)*0.034-0.071*crease*maxf(0,p.y))
			var z := r*cos(twist)*0.94
			row.append(Vector3(x,y,z))
			var base := Color("fa9028").lerp(Color("ffbf53"),smoothstep(-0.9,0.8,y))
			var blush := smoothstep(0.21,1.06,0.69*x+0.47*y+0.55*z)
			var col := base.lerp(Color("f56638"),blush)
			col = col.lerp(Color("c45c22"),0.53*crease*p.x)
			paint.append(col)
		rings.append(row)
		colors.append(paint)
	skin(rings,colors,Vector3.UP)
	var fork := Vector3(-0.023,1.102,0)
	rod(Vector3(0.045,0.751,0),fork,0.061,BARK,7,0.046)
	rod(fork-Vector3.UP*0.022,Vector3(-0.136,1.308,-0.018),0.048,WOOD,7,0.039)
	rod(Vector3(-0.129,1.295,-0.018),Vector3(-0.148,1.321,-0.019),0.04,OAK,7)
	# A folded leaf with a raised midrib and a pointed, slightly drooping end.
	var mid := [fork,Vector3(-0.294,1.197,0.065),Vector3(-0.564,1.235,0.126),
		Vector3(-0.765,1.20,0.158),Vector3(-1.008,1.04,0.19)]
	var widths := [0.0,0.182,0.249,0.173,0.0]
	for side: int in [-1,1]:
		var edge := []
		for i in mid.size():
			edge.append(mid[i]+Vector3(0.15*side,-0.32-0.42*side,side*0.891)*widths[i])
		for i in range(1,mid.size()):
			var green := LEAF if side>0 else Color("98c141")
			quad(mid[i-1],mid[i],edge[i],edge[i-1],green)
			quad(edge[i-1],edge[i],mid[i],mid[i-1],green)
	for i in range(1,mid.size()):
		rod(mid[i-1],mid[i],0.017-i*0.002,Color("b8cc4a"),5,0.015-i*0.002)

func gooseberry() -> void:
	var axis := Vector3(-0.84,0.245,-0.47).normalized()
	var across := axis.cross(Vector3.UP).normalized()
	var around := across.cross(axis)
	var rings := []
	var colors := []
	# Nine longitudinal veins, coloured into the skin to avoid alpha sorting and extra draws.
	for j in 11:
		var t := PI*j/10
		var radius := 0.91*sin(t) if j>0 and j<10 else 0.0
		var pole := -1.16*cos(t)
		var row := PackedVector3Array()
		var paint := PackedColorArray()
		for rib in 9:
			for offset: float in [-0.5,-0.075,0,0.075]:
				var a := TAU*(rib+offset)/9+0.09*sin(t)
				var direction := across*sin(a)+around*cos(a)
				var vein := 1.0 if offset==0 else 0.0
				var r := radius*(1.0-0.033*pole+0.011*cos(3*a)-vein*0.007)
				row.append(axis*pole+direction*r)
				var base := Color("83b54c").lerp(Color("bade68"),radius)
				var glow := smoothstep(-0.5,0.89,direction.y*radius+pole*0.18)
				var col := base.lerp(Color("dcef83"),glow*0.63)
				paint.append(col.lerp(Color("f2f7bd"),vein*radius*0.69))
		rings.append(row)
		colors.append(paint)
	skin(rings,colors,axis)
	var bent := axis*1.31+Vector3.UP*0.043
	rod(axis*1.084,bent,0.102,Color("71963a"),7,0.061)
	rod(bent-0.016*axis,bent+axis*0.148+Vector3.UP*0.12,0.062,Color("77933f"),7,0.046)
	# Dried flower: five curled sepals and the remnant of the style.
	rod(-axis*1.126,-axis*1.244,0.162,BARK,8,0.096)
	for i in 5:
		var a := TAU*i/5
		var radial := across*sin(a)+around*cos(a)
		var bend := -axis*1.265+radial*0.145
		var tip := -axis*(1.35+0.055*sin(i*4))+radial*0.185
		rod(-axis*1.176+radial*0.052,bend,0.062,Color("915228"),5,0.044)
		rod(bend,tip,0.046,Color("b97635"),5,0.009)
	rod(-axis*1.2,-axis*1.395,0.051,BARK,5,0.019)
