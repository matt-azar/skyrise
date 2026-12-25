class_name HospitalPharmacyGlobe
extends Prop
## A show globe: a great glass drop of colored water with a lamp behind it. Three
## little bottles beside it add blue, red and yellow, and a tap lets it run clear.

@export var blue := 1.0 ## Drops of each color to begin with.
@export var red := 0.0
@export var yellow := 0.0
@export var dyes_to := 1.0 ## Which side the little bottles stand on.

const OF: Array[Color] = [Color("0c2cb8"), Color("b80a20"), Color("f09a04")]
const NAMES: Array[String] = ["blue", "red", "yellow"]
const MOST := 6.0
const TALL := 0.33

var drops: Array[float] = [0.0, 0.0, 0.0]

var _paint: ShaderMaterial
var _tween: Tween


func _ready() -> void:
	remember()
	drops = [blue, red, yellow]
	_paint = ShaderMaterial.new()
	_paint.shader = preload("res://game/props/hospital/pharmacy_globe.gdshader")
	_paint.set_shader_parameter("top", TALL)
	_paint.set_shader_parameter("level", 0.262)
	_paint.set_shader_parameter("water", mixture())
	_paint.set_shader_parameter("added", mixture())
	var globe := part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.03, 0.006), Vector2(0.075, 0.04), Vector2(0.112, 0.095), Vector2(0.12, 0.145), Vector2(0.108, 0.195), Vector2(0.075, 0.238), Vector2(0.04, 0.262), Vector2(0.027, 0.285), Vector2(0.027, 0.318), Vector2(0.036, 0.324), Vector2(0.036, 0.332), Vector2(0, 0.333)]), _paint, 32), Vector3(0, 0.15, 0))
	globe.visibility_range_end = 0.0
	var stopper := part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.022, 0), Vector2(0.03, 0.02), Vector2(0.012, 0.032), Vector2(0.026, 0.055), Vector2(0.028, 0.08), Vector2(0.012, 0.115), Vector2(0, 0.14)]), Blocks.material("#dfe6ee r0.05 a0.7"), 16), Vector3(0, 0.483, 0))
	stopper.name = "Stopper"
	var x := 0.23 * dyes_to
	var glass := HospitalGlassware.new()
	add_child(glass)
	for i: int in 3:
		var z := (i - 1) * 0.085
		glass.add(0, Transform3D(Basis.from_scale(Vector3.ONE * 0.58), Vector3(x, 0.016, z)), OF[i], 0.5, 0.7, 0.0)
		var made := handle("Add a drop of " + NAMES[i], Vector3(0.09, 0.17, 0.08), Vector3(x, 0.09, z), _drop.bind(i))
		made.name = NAMES[i].capitalize()
	glass.finish()
	part(HospitalPharmacy.joined({"#23211f r0.55 m0.3": [[Blocks.box_mesh(Vector3(0.08, 0.016, 0.27), "#23211f r0.55 m0.3"), Vector3(x, 0.008, 0)]]}), Vector3.ZERO)
	var tap := handle("Let it run clear", Vector3(0.09, 0.09, 0.12), Vector3(0, 0.13, 0.15), _drain)
	tap.name = "Drain"


func capture() -> Array:
	return drops


func restore(state: Variant) -> void:
	if state is Array and (state as Array).size() == 3:
		for i: int in 3:
			drops[i] = float(state[i])
	_paint.set_shader_parameter("water", mixture())
	_paint.set_shader_parameter("added", mixture())
	_paint.set_shader_parameter("mixed", 1.0)


## What color the drops make together. Dyes take light away, so they multiply.
func mixture() -> Color:
	var all := drops[0] + drops[1] + drops[2]
	if all < 0.01:
		return Color("cfe0ea")
	var light := Vector3.ONE
	for i: int in 3:
		var share := drops[i] / all
		light *= Vector3(pow(maxf(OF[i].r, 0.03), share), pow(maxf(OF[i].g, 0.03), share), pow(maxf(OF[i].b, 0.03), share))
	light /= maxf(light.x, maxf(light.y, light.z)) * 1.1 # A lamp behind keeps it bright.
	var strong := clampf(all / 1.5, 0.0, 1.0)
	return Color("cfe0ea").lerp(Color(light.x, light.y, light.z), strong)


func _drop(_player: Player, which: int) -> void:
	if drops[0] + drops[1] + drops[2] >= MOST:
		for i: int in 3: # Some runs off to make room.
			drops[i] *= 0.7
	drops[which] += 1.0
	sound("hospital_pharmacy_drop", Vector3(0, 0.45, 0), -4.0)
	_become(3.2)


func _drain(_player: Player) -> void:
	drops = [0.0, 0.0, 0.0]
	sound("hospital_pharmacy_cup", Vector3(0, 0.15, 0.1), -4.0, 0.8)
	_become(2.2)


func _become(seconds: float) -> void:
	if _tween != null and _tween.is_running():
		_paint.set_shader_parameter("water", (_paint.get_shader_parameter("water") as Color).lerp(_paint.get_shader_parameter("added") as Color, float(_paint.get_shader_parameter("mixed"))))
		_tween.kill()
	else:
		_paint.set_shader_parameter("water", _paint.get_shader_parameter("added"))
	_paint.set_shader_parameter("added", mixture())
	_paint.set_shader_parameter("mixed", 0.0)
	_tween = create_tween()
	_tween.tween_property(_paint, "shader_parameter/mixed", 1.0, seconds)
