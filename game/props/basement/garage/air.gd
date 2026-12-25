extends Prop
## A tire on the stand and the air hose for it, facing +Z. Hold Space to fill it.
## Thirty-two pounds is right, and the machine rings when it gets there.

const RIGHT := 32.0
const FULL := 60.0

var pressure := 11.0

var _station: PropStation
var _needle: Node3D
var _tire: MeshInstance3D
var _air: AudioStreamPlayer3D
var _rang := false


func _ready() -> void:
	rounded(Vector3(0.4, 1.35, 0.32), 0.05, Vector3(0.55, 0.675, 0), "#b3230f r0.4")
	lathe([Vector2(0.21, -0.05), Vector2(0.21, 0.05), Vector2(0.19, 0.06), Vector2(0.0, 0.06)], Vector3(0.55, 1.5, 0.02), "chrome").rotation.x = PI / 2.0
	cylinder(0.185, 0.004, Vector3(0.55, 1.5, 0.083), "#efe9d8 r0.5").rotation.x = PI / 2.0
	for i: int in 7:
		var angle := deg_to_rad(225.0 - 45.0 * i)
		words(str(i * 10), 0.036, Vector3(0.55 + cos(angle) * 0.14, 1.5 + sin(angle) * 0.14, 0.087), Color("2a2320"), "sign")
	words("AIR", 0.13, Vector3(0.55, 1.12, 0.163), Color("f2e6c6"), "bold")
	words("32", 0.05, Vector3(0.55, 1.44, 0.087), Color("b3230f"), "bold")
	_needle = pivot(Vector3(0.55, 1.5, 0.09))
	box(Vector3(0.008, 0.13, 0.003), Vector3(0, 0.05, 0), "#b3230f r0.5", _needle)
	tube([Vector3(0.38, 0.9, 0.05), Vector3(0.2, 0.5, 0.3), Vector3(0.0, 0.2, 0.36), Vector3(-0.2, 0.45, 0.24), Vector3(-0.28, 0.72, 0.16)], 0.013, "#1b1b1b r0.7")
	# The stand and its wheel.
	box(Vector3(0.62, 0.42, 0.4), Vector3(-0.35, 0.21, 0), "#4b5f6a r0.6")
	var hub := pivot(Vector3(-0.35, 0.8, 0.0))
	hub.rotation.y = -PI / 2.0
	var mesh_of := (load("res://art/models/garage_cars/boxy.glb") as PackedScene).instantiate()
	_tire = part((mesh_of.find_child("Wheel") as MeshInstance3D).mesh, Vector3.ZERO, hub)
	mesh_of.free()
	var look := ShaderMaterial.new()
	look.shader = load("res://game/props/basement/garage/car.gdshader")
	look.set_shader_parameter(&"grain", load("res://art/textures/garage/grain.webp"))
	_tire.material_override = look
	_tire.set_instance_shader_parameter(&"dust", 0.15)
	Blocks.add_shape(self, "Body", Vector3(1.3, 1.3, 0.42), Vector3(0.05, 0.65, 0))
	_station = station("Fill the tire", "Hold Space  Fill     Q  Let some out     Esc  Done", Vector3(1.3, 1.0, 0.3), Vector3(0.05, 1.1, 0.2), Vector3(0.12, 1.42, 1.25), Vector3(0.12, 1.12, 0.0))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"extra"):
			pressure = maxf(pressure - 6.0, 0.0)
			_rang = false
			sound("garage_hiss", _tire.get_parent_node_3d().position, -6.0))
	_station.began.connect(func() -> void: set_process(true))
	_air = loop("loop_garage_air", Vector3(-0.3, 0.7, 0.1), -10.0, 14.0)
	Blocks.light_from_probes(self)
	remember()
	_show()
	set_process(false)


func _process(delta: float) -> void:
	var filling := _station.is_held()
	if _air.playing != filling:
		_air.playing = filling
	if filling:
		pressure += delta * 5.0
		if pressure >= RIGHT and not _rang:
			_rang = true
			sound("garage_bell", Vector3(0.5, 1.3, 0), 0.0, 1.2)
			if absf(pressure - RIGHT) < 1.0:
				Captions.say(self, "32 pounds. The tire is full.")
		if pressure > FULL - 8.0: # The valve gives before the tire does.
			sound("garage_hiss", Vector3(-0.3, 0.8, 0), 2.0, 0.9)
			Captions.say(self, "The relief valve let some air out.")
			pressure = 18.0
			_rang = false
	_show()
	if not _station.in_use():
		_air.stop()
		set_process(false)


func _show() -> void:
	_needle.rotation.z = deg_to_rad(135.0 - 270.0 * clampf(pressure / FULL, 0.0, 1.0))
	var flat := clampf(1.0 - pressure / 26.0, 0.0, 1.0)
	(_tire.get_parent() as Node3D).scale = Vector3(1.0 + flat * 0.12, 1.0 - flat * 0.09, 1.0)


func capture() -> Variant:
	return pressure


func restore(state: Variant) -> void:
	pressure = state
	_rang = pressure >= RIGHT
	_show()
