extends LabFilesInside
## What the Article hummed in its first week, copied onto a music box by Dr. Halasz.

const SECONDS := 17.5

var _barrel: Node3D
var _crank: Node3D
var _comb: MeshInstance3D
var _song: AudioStreamPlayer3D
var _left := 0.0


func fill() -> void:
	straw(40, 0.05)
	var art := BowlingAssembly.new()
	art.rounded(Vector3(0.42, 0.14, 0.26), 0.01, Vector3(0, 0.12, 0.02), "#6a4326 r0.4")
	art.rounded(Vector3(0.38, 0.012, 0.22), 0.004, Vector3(0, 0.194, 0.02), "#2a1c14 r0.6")
	art.rounded(Vector3(0.42, 0.02, 0.27), 0.006, Vector3(0, 0.29, -0.16), "#6a4326 r0.4", Vector3(74, 0, 0))
	for side: float in [-1.0, 1.0]:
		art.box(Vector3(0.012, 0.05, 0.03), Vector3(side * 0.125, 0.22, 0.05), "#b08d4a r0.35 m0.85")
	art.box(Vector3(0.24, 0.006, 0.07), Vector3(0, 0.222, -0.01), "#a9adae r0.25 m0.9")
	for i: int in 24:
		art.box(Vector3(0.0065, 0.003, 0.05), Vector3(-0.115 + i * 0.01, 0.222, 0.018 - 0.0006 * i), "#c3c7c8 r0.2 m0.9")
	art.text("COPIED BY EAR.  I.H.  AUG 1947", 0.014, Vector3(0, 0.13, 0.1512), "#d9b766 r0.4", "typed")
	crate.part(art.build(), Vector3.ZERO, self)
	_barrel = crate.pivot(Vector3(0, 0.222, 0.062), self)
	var drum := BowlingAssembly.new()
	drum.cylinder(0.022, 0.235, Vector3.ZERO, "#b08d4a r0.3 m0.9", Vector3(0, 0, 90), 24)
	for i: int in 90:
		var a := i * 2.399
		drum.box(Vector3(0.0018, 0.004, 0.0018), Vector3(-0.112 + fmod(i * 7, 24) * 0.0098, cos(a) * 0.0235, sin(a) * 0.0235), "#8a6a34 r0.3 m0.9", Vector3(rad_to_deg(a), 0, 0))
	crate.part(drum.build(), Vector3.ZERO, _barrel)
	_crank = crate.pivot(Vector3(0.212, 0.14, 0.04), self)
	var handle_art := BowlingAssembly.new()
	handle_art.tube([Vector3(0, 0, 0), Vector3(0.022, 0, 0), Vector3(0.022, 0.05, 0), Vector3(0.028, 0.05, 0)], 0.004, "#a9adae r0.3 m0.85")
	handle_art.cylinder(0.009, 0.03, Vector3(0.042, 0.05, 0), "#e4dfcd r0.4", Vector3(0, 0, 90), 12)
	crate.part(handle_art.build(), Vector3.ZERO, _crank)
	_song = crate.loop("lab_files_hum_tune", Vector3(0, 0.25, 0.05), -4.0, 14.0, self)
	use("Wind it", Vector3(0.46, 0.24, 0.3), Vector3(0.01, 0.17, 0.03), func(_player: Player) -> void:
		if _left > 0.0:
			_left = 0.0
			_song.stop()
			return
		hear("lab_files_wind", -9.0)
		create_tween().tween_property(_crank, "rotation:x", _crank.rotation.x + TAU * 2.0, 0.8)
		await get_tree().create_timer(0.9, false).timeout
		if crate.is_open:
			_left = SECONDS
			_song.play()).name = "MusicBox"


func reach(on: bool) -> void:
	super(on)
	if not on and _song != null:
		_left = 0.0
		_song.stop()


func _process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	_barrel.rotation.x += delta * 0.7 * clampf(_left / 4.0, 0.3, 1.0)
	_crank.rotation.x -= delta * 1.2
	if _left <= 0.0:
		tell("It stops. It sounded like a question.")
