class_name HauntedShadows
extends HauntedAtticProp
## A sheet with a lamp behind it, for making animals with your hands. After a
## while somebody else joins in from the other side.

const SHEET := Vector3(0, 1.5, 0.02)
const HINT := "[1]-[6]  Animals      [WASD]  Move      [Space]  Wiggle      [Esc]  Leave"

var company := 0.0 ## How long they have been there, or below 0 until they come.

var _station: PropStation
var _view: SubViewport
var _art: HauntedShadowSheet
var _face: StandardMaterial3D
var _clock := 0.0
var _met := false


func _ready() -> void:
	_view = SubViewport.new()
	_view.size = Vector2i(HauntedShadowSheet.SIZE)
	_view.disable_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_view)
	_art = HauntedShadowSheet.new()
	_art.size = HauntedShadowSheet.SIZE
	_art.at = Vector2(320, 900)
	_view.add_child(_art)
	_face = StandardMaterial3D.new()
	_face.albedo_color = Color(0.25, 0.22, 0.18)
	_face.emission_enabled = true
	_face.emission_texture = _view.get_texture()
	_face.emission = Color.BLACK
	_face.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	_face.emission = Color.WHITE
	_face.emission_energy_multiplier = 0.9
	sheet(Vector2(1.6, 1.1), _face, SHEET)
	lamp(SHEET + Vector3(0, 0, 0.35), Color("ffc070"), 0.4, 2.2)
	_station = station("Make a shadow", HINT, Vector3(1.6, 1.1, 0.12), SHEET, SHEET + Vector3(0, 0.02, 1.15), SHEET)
	_station.field_of_view = 62.0
	_station.pressed.connect(func(event: InputEvent) -> void:
		var picked := Captions.picked(event)
		if picked >= 0 and picked < HauntedShadowSheet.NAMES.size():
			show_animal(picked))
	_station.began.connect(func() -> void:
		_art.at = Vector2(330, 520)
		company = -11.0
		_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		set_process(true)
		show_animal(_art.kind)
		fact("haunted_attic_shadows"))
	_station.finished.connect(func() -> void:
		_art.at = Vector2(320, 900)
		if company < 1.0:
			_art.other_kind = -1
		_art.queue_redraw()
		# Theirs is still there when you have taken your hands away.
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE
		set_process(false))
	set_process(false)


func show_animal(which: int) -> void:
	_art.kind = which
	Captions.say(self, HauntedShadowSheet.NAMES[which].capitalize().replace(" ", " ") + ".")
	sound("haunted_attic_flutter", SHEET, -24.0, 1.4)


func _process(delta: float) -> void:
	_clock += delta
	var stick := _station.stick()
	var goal := (_art.at + stick * delta * 300.0).clamp(Vector2(120, 150), Vector2(520, 330)) if _art.at.y <= 331.0 else _art.at.lerp(Vector2(330, 260), 1.0 - exp(-delta * 4.0))
	_art.at = goal
	_art.move = 0.5 + 0.5 * sin(_clock * 11.0) if _station.is_held() else 0.12 + 0.1 * sin(_clock * 1.7)
	var at_home := house()
	company += delta
	if company > 0.0 and (at_home == null or not at_home.is_at_peace()):
		if _art.other_kind < 0:
			_art.other_kind = (_art.kind + 2) % 6
			_art.other_at = Vector2(860, 230)
			if not _met:
				_met = true
				Captions.say(self, "Those are not your hands.")
			if at_home != null:
				at_home.gutter(global_position, 4.0)
		# It comes close, does as you do a moment later, and is gentle about it.
		_art.other_at = _art.other_at.lerp(_art.at + Vector2(170 if _art.at.x < 330 else -170, -20), 1.0 - exp(-delta * 0.9))
		_art.other_move = 0.5 + 0.5 * sin(_clock * 6.0 - 1.2) if fmod(_clock, 5.0) > 2.6 else 0.1
		if fmod(company, 7.0) < delta and company > 6.0:
			_art.other_kind = _art.kind
	_art.queue_redraw()
