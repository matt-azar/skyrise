extends Prop
## Cass's floor polisher. Switch it on and it hums where it stands, turning its brush
## and leaving one very clean circle.

const SECONDS := 40.0

var _on := false
var _brush: Node3D
var _body: Node3D
var _shine: MeshInstance3D
var _polish: StandardMaterial3D
var _hum: AudioStreamPlayer3D
var _clean := 0.0
var _clock := 0.0


func _ready() -> void:
	var steel := HospitalFront.STEEL
	_body = pivot(Vector3.ZERO)
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0.2, 0.045), Vector2(0.215, 0.06), Vector2(0.21, 0.12), Vector2(0.17, 0.16), Vector2(0.1, 0.175), Vector2(0.095, 0.33), Vector2(0.08, 0.36), Vector2(0, 0.37)], Vector3.ZERO, HospitalFront.COBALT, Vector3.ZERO, 32)
	made.lathe([Vector2(0.216, 0), Vector2(0.226, 0.006), Vector2(0.226, 0.022), Vector2(0.216, 0.028)], Vector3(0, 0.05, 0), HospitalFront.RUBBER, Vector3.ZERO, 32)
	made.lathe([Vector2(0.0965, 0), Vector2(0.099, 0.006), Vector2(0.0965, 0.012)], Vector3(0, 0.2, 0), steel, Vector3.ZERO, 28)
	made.lathe([Vector2(0.0965, 0), Vector2(0.099, 0.006), Vector2(0.0965, 0.012)], Vector3(0, 0.3, 0), steel, Vector3.ZERO, 28)
	made.tube([Vector3(0, 0.2, -0.1), Vector3(0, 0.26, -0.15), Vector3(0, 1.0, -0.34), Vector3(0, 1.05, -0.36)], 0.014, steel)
	made.tube([Vector3(-0.17, 1.04, -0.42), Vector3(-0.12, 1.05, -0.37), Vector3(0.12, 1.05, -0.37), Vector3(0.17, 1.04, -0.42)], 0.013, steel)
	for side: float in [-1.0, 1.0]:
		made.tube([Vector3(side * 0.17, 1.04, -0.42), Vector3(side * 0.2, 1.03, -0.5)], 0.018, HospitalFront.RUBBER)
		made.cylinder(0.04, 0.02, Vector3(side * 0.09, 0.045, -0.2), HospitalFront.RUBBER, Vector3(0, 0, 90), 16)
	made.rounded(Vector3(0.09, 0.06, 0.05), 0.012, Vector3(0, 1.07, -0.35), HospitalFront.BLACK)
	made.text("GLEAM", 0.045, Vector3(0, 0.235, 0.0985), HospitalFront.ENAMEL, "script")
	for i: int in 5: # The cord, hung over its hook
		var loop_path: Array[Vector3] = []
		for k: int in 13:
			var turn := TAU * k / 12.0
			loop_path.append(Vector3(sin(turn) * (0.055 + i * 0.004), 0.74 + cos(turn) * (0.13 + i * 0.006), -0.255 - 0.026 * cos(turn) * 1.2 + 0.03 + i * 0.006))
		made.tube(loop_path, 0.0045, HospitalFront.BLACK, 5)
	HospitalFront.still(_body, made)
	_brush = pivot(Vector3(0, 0.022, 0), _body)
	made = BowlingAssembly.new()
	made.cylinder(0.19, 0.04, Vector3.ZERO, "#cfc4a4 r1", Vector3.ZERO, 28)
	for i: int in 5:
		made.box(Vector3(0.015, 0.041, 0.17), Vector3(sin(TAU * i / 5.0), 0, cos(TAU * i / 5.0)) * 0.105, "#8a7c5c r1", Vector3(0, i * 72.0, 0))
	HospitalFront.still(_brush, made)
	_polish = StandardMaterial3D.new()
	_polish.albedo_color = Color(0.85, 0.75, 0.66, 0.0)
	_polish.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_polish.roughness = 0.04
	_polish.metallic_specular = 0.9
	var disc := CylinderMesh.new()
	disc.top_radius = 0.42
	disc.bottom_radius = 0.42
	disc.height = 0.002
	disc.rings = 0
	disc.radial_segments = 40
	disc.material = _polish
	_shine = part(disc, Vector3(0, 0.003, 0))
	_shine.hide()
	_hum = loop("loop_polisher", Vector3(0, 0.3, 0), -14.0, 16.0)
	handle("Switch on the polisher", Vector3(0.46, 1.15, 0.6), Vector3(0, 0.57, -0.12), func(_player: Player) -> void: _switch(not _on)).name = "Switch"
	set_process(false)


func _switch(now: bool) -> void:
	_on = now
	sound("switch", Vector3(0, 1.0, -0.3), -8.0)
	(get_node(^"Switch") as Interactable).prompt = "Switch off the polisher" if now else "Switch on the polisher"
	if now:
		_clock = 0.0
		_shine.show()
		_hum.play()
		set_process(true)
	else:
		_hum.stop()


func _process(delta: float) -> void:
	_clock += delta
	if _on:
		_brush.rotation.y += delta * 13.0
		_clean = minf(_clean + delta / SECONDS, 1.0)
		var sway := Vector3(sin(_clock * 1.7) * 0.035, 0, cos(_clock * 1.3) * 0.035 - 0.035)
		_body.position = _body.position.lerp(sway, 1.0 - exp(-3.0 * delta))
		if _clean >= 1.0:
			_switch(false)
			Captions.say(self, "One very clean circle. Now the rest looks worse.")
	else: # The shine wears off by itself.
		_body.position = _body.position.lerp(Vector3.ZERO, 1.0 - exp(-4.0 * delta))
		_clean = maxf(_clean - delta / 120.0, 0.0)
		if _clean <= 0.0:
			_shine.hide()
			set_process(false)
	_polish.albedo_color.a = _clean * 0.22
