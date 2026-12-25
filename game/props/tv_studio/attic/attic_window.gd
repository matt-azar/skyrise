extends Prop
## The round attic window, with a cardboard moon on a string. Pulling the string
## raises or lowers it. It lights up when the player plays its tune.

const GROUP := &"attic_moon"
const HIGH := 0.2
const LOW := -0.62

var up := true
var awake := false

var _moon: Node3D
var _light: OmniLight3D
var _face: StandardMaterial3D
var _handle: Interactable
var _time := 0.0


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.66
	disc.bottom_radius = 0.66
	disc.height = 0.01
	disc.material = AtticKit.canvas(AtticPainting.texture(self, "sky_night", Vector2i(256, 256)), 0.35)
	part(disc, Vector3.ZERO).rotation = Vector3(PI / 2.0, 0, 0)
	_moon = pivot(Vector3(0.12, HIGH, 0.035))
	_face = Blocks.paint("#f0dfae r0.9").duplicate() as StandardMaterial3D
	_face.emission_enabled = true
	_face.emission = Color("f6d99a")
	var outline := PackedVector2Array(AtticKit.disc(0.2, 40))
	part(Shapes.prism(outline, 0.012, _face), Vector3.ZERO, _moon)
	for side: float in [-1.0, 1.0]:
		var lid: Array[Vector3] = []
		for i: int in 9:
			var angle := PI + PI * i / 8.0
			lid.append(Vector3(side * 0.075 + cos(angle) * 0.035, 0.02 + sin(angle) * 0.022, 0.009))
		tube(lid, 0.005, "#7a4a2a r0.9", _moon)
		part(Shapes.prism(PackedVector2Array(AtticKit.disc(0.026, 16)), 0.004, Blocks.material("#e0986a r0.9")), Vector3(side * 0.12, -0.05, 0.007), _moon)
	var smile: Array[Vector3] = []
	for i: int in 11:
		var angle := PI + 0.35 + (PI - 0.7) * i / 10.0
		smile.append(Vector3(cos(angle) * 0.06, -0.045 + sin(angle) * 0.045, 0.009))
	tube(smile, 0.006, "#7a4a2a r0.9", _moon)
	box(Vector3(0.004, 1.2, 0.004), Vector3(0, 0.79, -0.004), "#d9cfb8 r1", _moon)
	_light = lamp(Vector3(0.1, HIGH, 0.5), Color("ffe0a0"), 0.0, 4.0)
	# The string runs to a hook a child could reach.
	tube([Vector3(0.78, 0.35, 0.09), Vector3(0.785, -0.4, 0.1), Vector3(0.78, -1.1, 0.09)] as Array[Vector3], 0.004, "#d9cfb8 r1")
	ball(0.024, Vector3(0.78, -1.12, 0.09), AtticKit.ORANGE)
	_handle = handle("", Vector3(0.16, 0.9, 0.12), Vector3(0.78, -0.75, 0.11), func(_by: Player) -> void:
		up = not up
		sound("tv_attic_ratchet", Vector3(0.7, -0.5, 0.1), -8.0)
		_show(false))
	_show(true)


func capture() -> Variant:
	return {"up": up, "awake": awake}


func restore(state: Variant) -> void:
	up = bool(state.up)
	awake = bool(state.awake)
	_show(true)


## The tune was played on the toy piano.
func wake() -> void:
	awake = true
	up = true
	_show(false)


func _show(instant: bool) -> void:
	_handle.prompt = "Lower the moon" if up else "Raise the moon"
	var high := HIGH if up else LOW - 0.3
	var bright := 1.0 if awake and up else 0.0
	if instant:
		_moon.position.y = high
		_face.emission_energy_multiplier = 0.12 + bright * 1.4
		_light.light_energy = bright * 1.1
		_moon.visible = up
		return
	_moon.show()
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_parallel()
	tween.tween_property(_moon, "position:y", high, 1.6)
	tween.tween_property(_face, "emission_energy_multiplier", 0.12 + bright * 1.4, 2.0)
	tween.tween_property(_light, "light_energy", bright * 1.1, 2.0)
	if not up:
		tween.chain().tween_callback(_moon.hide)


func _process(delta: float) -> void:
	_time += delta
	_moon.rotation.z = sin(_time * 0.7) * 0.05
