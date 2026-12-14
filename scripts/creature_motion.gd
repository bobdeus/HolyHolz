class_name CreatureMotion
extends MeshInstance3D

enum Gait { CRAWL, SCURRY, HOP, WADDLE, FLY }
# Gait, cycles per second, and the painted animal's facing direction.
const SPECIES := {
	"Ladybird":[Gait.CRAWL,2.8,-1], "Field mouse":[Gait.SCURRY,2.6,1],
	"Red squirrel":[Gait.HOP,1.6,-1], "Snowshoe hare":[Gait.HOP,1.4,1],
	"Tree frog":[Gait.HOP,1.15,1], "Sand crab":[Gait.CRAWL,2.9,1],
	"Herring gull":[Gait.WADDLE,1.55,-1], "Hermit crab":[Gait.CRAWL,2.2,-1],
	"Glow mite":[Gait.CRAWL,3.0,-1], "Moon hare":[Gait.HOP,1.1,-1],
	"Lunar moth":[Gait.FLY,2.75,1], "Bumblebee":[Gait.FLY,6.0,-1],
	"Cottontail":[Gait.HOP,1.55,1], "Mallard":[Gait.WADDLE,1.85,-1],
}
# Each pair locates a moving part on the original painting (x, y, width, height)
# and gives its displacement on two beat phases (x, y, x, y). Coordinates run down the image.
const PARTS := {
	"Ladybird":[Vector4(.18,.80,.28,.25),Vector4(.11,-.07,0,.03),Vector4(.50,.90,.22,.22),Vector4(-.12,.08,0,0),Vector4(.85,.73,.20,.23),Vector4(.11,-.08,0,0)],
	"Field mouse":[Vector4(.12,.85,.35,.28),Vector4(.06,-.14,0,.06),Vector4(.52,.93,.18,.18),Vector4(-.13,-.05,0,.03),Vector4(.75,.84,.16,.19),Vector4(.14,.06,0,.04),Vector4(.77,.19,.28,.28),Vector4(.05,0,0,.035)],
	"Red squirrel":[Vector4(.74,.24,.45,.42),Vector4(.13,-.08,.04,.06),Vector4(.22,.66,.24,.25),Vector4(-.08,-.04,0,0),Vector4(.49,.92,.28,.21),Vector4(.14,-.06,0,.04)],
	"Snowshoe hare":[Vector4(.52,.13,.32,.29),Vector4(-.14,.07,-.04,0),Vector4(.78,.88,.20,.22),Vector4(.13,-.08,0,.04),Vector4(.32,.87,.30,.24),Vector4(-.13,-.06,0,0)],
	"Cottontail":[Vector4(.61,.12,.32,.32),Vector4(-.15,.07,-.04,0),Vector4(.76,.89,.23,.23),Vector4(.13,-.07,0,.04),Vector4(.32,.89,.33,.23),Vector4(-.13,-.06,0,0)],
	"Moon hare":[Vector4(.70,.13,.36,.34),Vector4(.17,.08,.04,0),Vector4(.22,.90,.23,.22),Vector4(-.13,-.08,0,.04),Vector4(.72,.87,.28,.22),Vector4(.13,-.06,0,0)],
	"Tree frog":[Vector4(.26,.81,.34,.26),Vector4(-.20,-.13,-.04,0),Vector4(.74,.92,.28,.25),Vector4(.17,-.08,0,.04),Vector4(.78,.26,.31,.30),Vector4(.03,-.06,0,0)],
	"Sand crab":[Vector4(.18,.72,.23,.30),Vector4(-.15,-.10,0,.04),Vector4(.32,.92,.16,.21),Vector4(.15,.07,0,.03),Vector4(.79,.86,.22,.24),Vector4(-.16,.09,0,0),Vector4(.89,.64,.17,.20),Vector4(.11,-.10,0,.02),Vector4(.23,.19,.21,.23),Vector4(0,0,.04,-.09),Vector4(.78,.21,.22,.25),Vector4(0,0,-.05,.08)],
	"Hermit crab":[Vector4(.12,.86,.21,.26),Vector4(.13,-.09,0,.03),Vector4(.42,.84,.19,.23),Vector4(-.13,.06,0,0),Vector4(.83,.79,.24,.25),Vector4(.14,-.08,0,.03),Vector4(.63,.31,.47,.40),Vector4(0,0,.025,-.035)],
	"Glow mite":[Vector4(.14,.78,.21,.23),Vector4(.13,-.10,0,0),Vector4(.45,.90,.19,.20),Vector4(-.14,.08,0,0),Vector4(.85,.76,.22,.24),Vector4(.14,-.10,0,.03),Vector4(.19,.38,.18,.28),Vector4(0,0,-.055,.025)],
	"Herring gull":[Vector4(.32,.91,.16,.18),Vector4(.17,-.09,0,.045),Vector4(.48,.94,.14,.18),Vector4(-.16,.09,0,.035),Vector4(.24,.22,.27,.30),Vector4(.045,-.03,0,.03),Vector4(.88,.52,.26,.22),Vector4(0,0,0,-.05)],
	"Mallard":[Vector4(.28,.90,.15,.17),Vector4(.17,-.09,0,.05),Vector4(.51,.94,.15,.17),Vector4(-.18,.09,0,.04),Vector4(.23,.21,.28,.30),Vector4(.055,-.04,0,.035),Vector4(.89,.47,.20,.21),Vector4(0,0,.015,-.06)],
	"Bumblebee":[Vector4(.79,.17,.36,.39),Vector4(-.15,.25,.08,.085),Vector4(.53,.15,.18,.31),Vector4(-.085,.17,.035,.05),Vector4(.20,.74,.25,.27),Vector4(0,0,0,.022)],
	"Lunar moth":[Vector4(.14,.29,.32,.49),Vector4(.24,.17,-.05,.04),Vector4(.86,.29,.32,.48),Vector4(-.24,.17,.05,.04),Vector4(.26,.72,.26,.24),Vector4(.11,.10,0,0),Vector4(.77,.72,.25,.23),Vector4(-.11,.10,0,0)],
}

var style: Gait
var rate: float
var painted_facing: int
var lift := 0.0
var stride := 1.0

func setup(specimen: String, sprite: Sprite3D, skin: ArrayMesh) -> void:
	var profile: Array = SPECIES[specimen]
	style = profile[0]
	rate = profile[1]
	painted_facing = profile[2]
	mesh = skin
	var dimensions := sprite.region_rect.size * sprite.pixel_size
	scale = Vector3(dimensions.x,dimensions.y,1.0)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func make_skin(specimen: String, sprite: Sprite3D, material: Material) -> ArrayMesh:
	const DIVISIONS := 20
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	builder.set_material(material)
	var parts: Array = PARTS[specimen]
	for y in DIVISIONS+1:
		for x in DIVISIONS+1:
			var uv := Vector2(x,y)/DIVISIONS
			var motion := Vector4.ZERO
			for i in range(0,parts.size(),2):
				var part: Vector4 = parts[i]
				var distance := (uv-Vector2(part.x,part.y))/Vector2(part.z,part.w)
				motion += parts[i+1]*exp(-1.65*distance.length_squared())
			builder.set_uv((sprite.region_rect.position+uv*sprite.region_rect.size)/sprite.texture.get_size())
			builder.set_uv2(Vector2(motion.x,-motion.y))
			builder.set_color(Color(0.5+motion.z,0.5-motion.w,0,1))
			builder.add_vertex(Vector3(uv.x-0.5,0.95-uv.y,0))
	for y in DIVISIONS:
		for x in DIVISIONS:
			var i := y*(DIVISIONS+1)+x
			for index in [i,i+1,i+DIVISIONS+1,i+1,i+DIVISIONS+2,i+DIVISIONS+1]:
				builder.add_index(index)
	var skin := builder.commit()
	skin.custom_aabb = AABB(Vector3(-0.86,-0.3,-0.8),Vector3(1.72,1.75,1.6))
	return skin

func pose(time: float, offset: float, flipped: bool) -> void:
	var cycle := fposmod(time*rate+offset/TAU,1.0)
	var angle := cycle*TAU
	var roll := 0.0
	lift = 0.0
	stride = 1.0
	match style:
		Gait.HOP:
			var flight := clampf((cycle-0.18)/0.60,0,1)
			lift = 4.0*flight*(1.0-flight)
			stride = lift*2.5
			roll = sin(flight*TAU)*0.12
		Gait.WADDLE:
			roll = sin(angle)*0.095
			lift = 0.15*absf(cos(angle))
			stride = 0.72+0.48*absf(cos(angle))
		Gait.FLY:
			lift = 0.85+0.30*sin(time*4.8+offset)
			roll = 0.06*sin(time*4.8+offset)
		_:
			lift = absf(cos(angle))*(0.12 if style==Gait.SCURRY else 0.048)
			stride = 0.86+0.22*absf(cos(angle))
	set_instance_shader_parameter("beat",Vector2(sin(angle),cos(angle)))
	set_instance_shader_parameter("pose_roll",roll)
	set_instance_shader_parameter("mirror",-1.0 if flipped else 1.0)
