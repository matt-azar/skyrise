extends Prop
## The bench under the pear tree, and the letter Brutus read there "by the exhalations".
## Each one that goes over lights a line or two. Then the half sentence wants piecing out.
## Its origin is on the bench, with the reader facing +Z.

const LINES: Array[String] = ["“Brutus, thou sleep’st: awake and see thyself.”", "“Shall Rome, &c.”", "“Speak, strike, redress!”"]
const ROWS: Array[float] = [0.29, 0.47, 0.64]
const ENDS: Array[String] = ["stand under one man’s awe?", "mend her gutters?", "have her supper?", "sleep soundly?"]
const REPLIES: Array[String] = ["", "It fits. The next paper on the desk would agree.", "It fits. Portia would like to know too.", "It fits, for everyone but one."]
const LOW := Transform3D(Basis.IDENTITY, Vector3(0.05, 0.012, 0.05))

var seat: PropStation
var lines_read := 0
var is_pieced := false

var _paper: MeshInstance3D
var _ink: ShaderMaterial
var _voice: Voice
var _tween: Tween
var _wait := 0.0
var _was_lit := false
var _is_asking := false


func _ready() -> void:
	seat = station("Read by the exhalations", "[Esc]  Put it down", Vector3(0.36, 0.12, 0.3), Vector3(0.05, 0.03, 0.05), Vector3(0, 0.78, -0.02), Vector3(0, 0.88, 1.6))
	seat.began.connect(_start)
	seat.finished.connect(_stop)
	seat.pressed.connect(_pressed)
	var sheet := QuadMesh.new()
	sheet.size = Vector2(0.35, 0.25)
	_ink = ShaderMaterial.new()
	_ink.shader = load("res://game/props/rome/brutus_paper.gdshader") as Shader
	_ink.set_shader_parameter(&"page", load("res://art/pictures/rome_brutus/awake.webp"))
	sheet.material = _ink
	_paper = part(sheet, Vector3.ZERO)
	_paper.transform = _lying()
	_voice = Voice.add_to(self, Vector3(0, 0.8, 0.3), -4.0)
	remember()
	set_process(false)


func capture() -> Dictionary:
	return {"pieced": is_pieced}


func restore(state: Dictionary) -> void:
	is_pieced = bool(state.get("pieced", false))


func _lying() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, 0.35 + PI) * Basis(Vector3.RIGHT, -PI / 2.0), LOW.origin)


func _start() -> void:
	lines_read = 0
	_wait = 0.7
	_was_lit = false
	_ink.set_shader_parameter(&"read", 0.0)
	seat.say_hint("Wait for the light      [Esc]  Put it down")
	var eye := seat.view.global_transform
	_move(global_transform.affine_inverse() * eye * Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, -0.055, -0.3)))
	sound("page", Vector3.ZERO, -12.0)
	set_process(true)


func _stop() -> void:
	if _is_asking:
		_is_asking = false
		RomeBrutusModels.unask(self)
	_ink.set_shader_parameter(&"gleam", 0.0)
	_move(_lying())
	set_process(false)


func _move(to: Transform3D) -> void:
	if _tween != null:
		_tween.kill()
	if not is_inside_tree():
		return
	var from := _paper.transform
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_method(func(share: float) -> void: _paper.transform = from.interpolate_with(to, share), 0.0, 1.0, 0.45)


func _process(delta: float) -> void:
	var air := RomeBrutusExhalations.of(self)
	if air == null or lines_read >= LINES.size():
		_ink.set_shader_parameter(&"gleam", move_toward(float(_ink.get_shader_parameter(&"gleam")), 0.75, delta * 0.6) if lines_read >= LINES.size() else 0.0)
		return
	var lit := air.brightness()
	var row := ROWS[lines_read]
	_ink.set_shader_parameter(&"gleam", lit)
	_ink.set_shader_parameter(&"gleam_at", Vector2(lerpf(-0.1, 1.1, air.progress()), row))
	if lit > 0.6 and not _was_lit:
		_was_lit = true
		Captions.say(self, LINES[lines_read], 2.6)
	elif _was_lit and air.is_over():
		_was_lit = false
		_ink.set_shader_parameter(&"read", row + 0.09)
		lines_read += 1
		_wait = 0.9
		if lines_read == LINES.size():
			_ink.set_shader_parameter(&"gleam_at", Vector2(0.5, ROWS[1]))
			_ask()
	elif air.is_over():
		_wait -= delta
		if _wait <= 0.0:
			air.whizz(air.to_local(to_global(Vector3(0, 0, 1.0))))


func _ask() -> void:
	seat.say_hint("Piece it out:  “Shall Rome ...”      [Esc]  Put it down")
	_is_asking = true
	Captions.offer(self, ENDS)


func _pressed(event: InputEvent) -> void:
	var picked := Captions.picked(event)
	if not _is_asking or picked < 0 or picked >= ENDS.size():
		return
	if picked > 0:
		Captions.say(self, REPLIES[picked])
		return
	_is_asking = false
	Captions.offer(self, [])
	seat.say_hint("[Esc]  Put it down")
	is_pieced = true
	_voice.speak("rome_brutus/piece")
	await _voice.said
	if seat.in_use():
		_voice.speak("rome_brutus/promise")
	Rome.play(self, "2.1")
