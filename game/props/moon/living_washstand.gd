extends Prop
## The washstand: a tap, seven toothbrushes and a mirror to breathe on. The basin is in the data.

const TAP := Vector3(0, 1.02, -0.06)
const MIRROR := Vector3(0, 1.58, -0.215)

var _drops: MoonLivingDrops
var _fog: StandardMaterial3D
var _writing: Label3D
var _busy := false


func _ready() -> void:
	tube([Vector3(0, 0.86, -0.17), Vector3(0, 1.05, -0.17), Vector3(0, 1.09, -0.14), Vector3(0, 1.08, -0.08), TAP], 0.012, "#b4b9bb r0.25 m0.85")
	_drops = MoonLivingDrops.new(Color(0.82, 0.88, 0.88, 0.75), TAP, 0.79 - TAP.y)
	_drops.blob = 0.01
	_drops.spread = 0.006
	_drops.landed = func() -> void: sound("moon_living_blob", Vector3(0, 0.86, 0), -16.0, randf_range(0.8, 1.2))
	add_child(_drops)
	handle("Wash your hands", Vector3(0.36, 0.26, 0.3), Vector3(0, 0.97, -0.02), func(_player: Player) -> void:
		if _drops.pouring:
			return
		_drops.pour(true)
		sound("moon_living_hiss", TAP, -14.0, 0.8)
		await get_tree().create_timer(2.0).timeout
		_drops.pour(false))
	var glass := QuadMesh.new()
	glass.size = Vector2(0.5, 0.62)
	var silver := StandardMaterial3D.new() # Not a picture of the room: that would mean drawing it twice.
	silver.albedo_color = Color("a9b6b2")
	silver.roughness = 0.12
	silver.metallic = 0.55
	glass.material = silver
	part(glass, MIRROR)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.025, 0.67, 0.025), 0.009, MIRROR + Vector3(side * 0.257, 0, 0), "#b4b9bb r0.3 m0.8")
		rounded(Vector3(0.53, 0.025, 0.025), 0.009, MIRROR + Vector3(0, side * 0.32, 0), "#b4b9bb r0.3 m0.8")
	var mist := QuadMesh.new()
	mist.size = Vector2(0.44, 0.4)
	_fog = StandardMaterial3D.new()
	_fog.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_fog.albedo_color = Color(0.92, 0.94, 0.93, 0.0)
	var soft := GradientTexture2D.new()
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0, Color.WHITE)
	soft.gradient.set_color(1, Color(1, 1, 1, 0))
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	_fog.albedo_texture = soft
	mist.material = _fog
	part(mist, MIRROR + Vector3(0, 0, 0.002))
	_writing = words("wash behind\nyour Earth", 0.05, MIRROR + Vector3(0, 0, 0.004), Color(0.35, 0.42, 0.4, 0.0), "hand")
	handle("Breathe on the mirror", Vector3(0.5, 0.6, 0.04), MIRROR + Vector3(0, 0, 0.01), func(_player: Player) -> void:
		if _busy:
			return
		_busy = true
		sound("moon_living_blow", MIRROR, -10.0, 0.8)
		var haze := create_tween()
		haze.tween_method(_mist, 0.0, 1.0, 0.9)
		haze.tween_interval(3.5)
		haze.tween_method(_mist, 1.0, 0.0, 3.0)
		await haze.finished
		_busy = false)
	# Seven toothbrushes in a rack.
	rounded(Vector3(0.34, 0.014, 0.05), 0.005, Vector3(0, 1.21, -0.2), "#e9ebe5 r0.4")
	var colors: Array[String] = ["#23303e", "#a84e2a", "#8fa392", "#c89a34", "#6f7a3a", "#d2571e", "#e9ebe5"]
	for i: int in 7:
		var x := (i - 3) * 0.045
		rounded(Vector3(0.008, 0.15, 0.006), 0.002, Vector3(x, 1.2, -0.185), colors[i] + " r0.35")
		rounded(Vector3(0.009, 0.026, 0.014), 0.003, Vector3(x, 1.265, -0.178), "#f4f4ee r0.9")
	handle("Count the toothbrushes", Vector3(0.36, 0.14, 0.06), Vector3(0, 1.19, -0.17), func(_player: Player) -> void:
		sound("click", Vector3(0, 1.2, -0.17), -14.0, 1.6)
		Captions.say(self, "Seven. They're all damp."))
	MoonLivingKit.Squash.parts(self)


func _mist(amount: float) -> void:
	_fog.albedo_color.a = amount * 0.7
	_writing.modulate.a = clampf(amount * 1.6 - 0.6, 0.0, 1.0) * 0.8
