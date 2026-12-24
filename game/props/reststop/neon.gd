extends Prop
## The motel's sign: turquoise tubes over an orange line that says whether
## there is room. The switches are in the office.

const TURQUOISE := "#19e6d8 r0.3 g3.2"
const ORANGE := "#ff5a1e r0.3 g3.4"
const COLD := "#39494a r0.3"

var _tubes: Dictionary[StringName, Array] = {&"sign_motel": [], &"sign_vacancy": [], &"sign_no": []}
var _glow: Dictionary[StringName, Array] = {&"sign_motel": [], &"sign_vacancy": [], &"sign_no": []}
var _lamp: OmniLight3D
var _warm: OmniLight3D
var _buzz: AudioStreamPlayer3D
var _bad: Array[MeshInstance3D] = [] # One letter with a poor connection.
var _until := 3.0
var _dark := false


func _ready() -> void:
	for side: float in [1.0, -1.0]:
		var face := pivot(Vector3.ZERO)
		face.rotation.y = 0.0 if side > 0.0 else PI
		_line(face, &"sign_motel", "HALFWAY", 0.46, Vector3(0, 6.62, 0.2), TURQUOISE)
		_line(face, &"sign_motel", "MOTEL", 0.66, Vector3(0, 5.95, 0.2), TURQUOISE)
		_line(face, &"sign_no", "NO", 0.3, Vector3(-0.78, 4.99, 0.2), ORANGE)
		_line(face, &"sign_vacancy", "VACANC", 0.3, Vector3(0.12, 4.99, 0.2), ORANGE)
		_bad.append(_line(face, &"sign_vacancy", "Y", 0.3, Vector3(0.78, 4.99, 0.2), ORANGE))
		(_glow[&"sign_motel"] as Array).append(RestStop.add_halo(face, Vector3(0, 6.2, 0.35), 4.6, Color(0.05, 0.6, 0.56, 0.22)))
		(_glow[&"sign_vacancy"] as Array).append(RestStop.add_halo(face, Vector3(0.1, 5.0, 0.35), 2.6, Color(1.0, 0.25, 0.05, 0.22)))
	_lamp = lamp(Vector3(0, 6.0, 1.2), Color("4af0e4"), 2.2, 8.5)
	_warm = lamp(Vector3(0, 4.6, 0.9), Color("ff6a30"), 1.4, 5.0)
	_buzz = loop("loop_reststop_neon", Vector3(0, 4.8, 0), -13.0, 14.0)
	var stop := RestStop.of(self)
	stop.changed.connect(func(key: StringName) -> void:
		if key in _tubes:
			_show())
	_show()


func _line(face: Node3D, key: StringName, text: String, height: float, at: Vector3, paint: String) -> MeshInstance3D:
	var mesh := TextMesh.new()
	mesh.text = text
	mesh.font = Lettering.font("neon")
	mesh.font_size = 64
	mesh.pixel_size = height / 64.0
	mesh.depth = 0.02
	mesh.curve_step = 3.0
	mesh.material = Blocks.material(paint)
	var tube_ := part(mesh, at, face)
	tube_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(_tubes[key] as Array).append(tube_)
	return tube_


func _show() -> void:
	var stop := RestStop.of(self)
	var lit := 0
	for key: StringName in _tubes:
		var on := bool(stop.value(key, key != &"sign_no"))
		lit += 1 if on else 0
		for tube_: MeshInstance3D in _tubes[key]:
			tube_.material_override = null if on else Blocks.material(COLD)
		for halo: MeshInstance3D in _glow[key]:
			halo.visible = on
	var motel := bool(stop.value(&"sign_motel", true))
	var room := bool(stop.value(&"sign_vacancy", true))
	_lamp.visible = motel
	_warm.visible = room
	stop.light("motel", motel)
	stop.light("vacancy", room)
	if lit == 0:
		_buzz.stop()
	elif not _buzz.playing:
		_buzz.play()


func _process(delta: float) -> void:
	_until -= delta
	if _until > 0.0:
		return
	_dark = not _dark
	_until = randf_range(0.03, 0.16) if _dark or randf() < 0.7 else randf_range(2.0, 11.0)
	if bool(RestStop.of(self).value(&"sign_vacancy", true)):
		for tube_: MeshInstance3D in _bad:
			tube_.material_override = Blocks.material(COLD) if _dark else null
