extends PenthouseRoom
## Glass that mists over while hot water runs, and has words written on it when it
## does. As a mirror its silver is a little blind, so it never has to show anybody.

const HOT := &"penthouse_hot_water"
const WRITTEN: Array[String] = ["1", "9:40", "Ivy", "1", "still 1", "on the way up"]

@export var width := 1.7
@export var height := 0.95
@export var mirror := true
@export var first := 0

var fog := 0.0
var size := Vector2.ONE

var _mist: StandardMaterial3D
var _pane: MeshInstance3D
var _label: Label3D
var _handle: Interactable
var _word := 0


func _ready() -> void:
	_word = first
	size = Vector2(width, height)
	if mirror:
		box(Vector3(size.x, size.y, 0.004), Vector3(0, size.y / 2.0, 0.002), "#a6aaa6 r0.09 m1")
	_mist = StandardMaterial3D.new()
	_mist.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mist.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mist.albedo_color = Color(0.72, 0.75, 0.74, 0.0)
	_mist.roughness = 0.9
	var speck := FastNoiseLite.new()
	speck.frequency = 0.02
	var clouds := NoiseTexture2D.new()
	clouds.width = 128
	clouds.height = 128
	clouds.noise = speck
	var tones := Gradient.new()
	tones.set_color(0, Color(1, 1, 1, 0.78))
	tones.set_color(1, Color(1, 1, 1, 1.0))
	clouds.color_ramp = tones
	_mist.albedo_texture = clouds
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = _mist
	_pane = part(quad, Vector3(0, size.y / 2.0, 0.006))
	_label = words("", minf(size.y * 0.42, 0.42), Vector3(size.x * -0.17, size.y * 0.52, 0.009), Color(0.13, 0.17, 0.17, 0.0), "hand")
	_label.rotation.z = 0.05
	_label.double_sided = true
	_handle = handle("Wipe the mirror" if mirror else "Wipe the glass", Vector3(size.x, size.y, 0.05), Vector3(0, size.y / 2.0, 0.0), func(_player: Player) -> void:
		if fog < 0.25:
			return
		sound(S + "wipe", Vector3(0, size.y / 2.0, 0), -6.0)
		_word += 1
		create_tween().tween_method(_mist_to, fog, 0.0, 0.5))
	_mist_to(0.0)
	var clock := Timer.new()
	clock.wait_time = 0.25
	clock.autostart = true
	clock.timeout.connect(_look_about)
	add_child(clock)


func _look_about() -> void:
	var hot := get_tree().get_nodes_in_group(HOT).size()
	if hot > 0:
		_mist_to(minf(fog + 0.25 * (0.045 + 0.02 * hot), 1.0))
	elif fog > 0.0:
		_mist_to(maxf(fog - 0.25 * 0.012, 0.0))


func _mist_to(now: float) -> void:
	fog = now
	_mist.albedo_color.a = fog * (0.72 if mirror else 0.6)
	_pane.visible = fog > 0.01
	_handle.enabled = fog > 0.25
	_label.text = WRITTEN[_word % WRITTEN.size()]
	_label.modulate.a = smoothstep(0.55, 0.95, fog) * (0.85 if mirror else 1.0)
	_label.visible = fog > 0.55
