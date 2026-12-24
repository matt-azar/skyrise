class_name HauntedShadows
extends HauntedAtticProp
## A sheet with a lamp behind it, for making animals with your hands.

const SHEET := Vector3(0, 1.5, 0.02)
const HINT := "[1]-[6]  Animals      [WASD]  Move      [Space]  Wiggle      [Esc]  Leave"

var _station: PropStation
var _view: SubViewport
var _art: HauntedShadowSheet
var _face: StandardMaterial3D
var _clock := 0.0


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
		_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		set_process(true)
		show_animal(_art.kind)
		fact("haunted_attic_shadows"))
	_station.finished.connect(func() -> void:
		_art.at = Vector2(320, 900)
		_art.queue_redraw()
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
	_art.queue_redraw()
