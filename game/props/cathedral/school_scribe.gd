class_name CathedralSchoolScribe
extends Prop
## Brother Anselm's desk by the window. The player writes the words he left out with
## the quill and rubs gold round the great letter, and the page stays finished.

const LEAN := 28.0
const SPOT := Vector3(-0.02, 0.9356, 0.3927)
const PAGE := Vector2(0.355, 0.48)
const HINT := "Hold [Click] to write or to rub on gold.      Trace the pale words, then rub the red ground of the letter.      [Esc]  Step away"
const STICK_SPEED := 190.0

var page: CathedralSchoolPage

var _station: PropStation
var _sheet: SubViewport
var _board: Node3D
var _quill: Node3D
var _stone: Node3D
var _light: OmniLight3D
var _is_down := false
var _was := Vector2.INF
var _at := Vector2(240, 520)
var _scratch: AudioStreamPlayer3D
var _rub: AudioStreamPlayer3D
var _quiet := 0.0


func _ready() -> void:
	remember()
	_board = pivot(SPOT)
	_board.rotation.x = deg_to_rad(LEAN)
	_sheet = SubViewport.new()
	_sheet.size = Vector2i(CathedralSchoolPage.SHEET * 1.5)
	_sheet.size_2d_override = Vector2i(CathedralSchoolPage.SHEET)
	_sheet.size_2d_override_stretch = true
	_sheet.disable_3d = true
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_sheet)
	page = CathedralSchoolPage.new()
	_sheet.add_child(page)
	page.draw.connect(func() -> void: _sheet.render_target_update_mode = SubViewport.UPDATE_ONCE)
	page.inked.connect(func() -> void: _hear(_scratch))
	page.gilded.connect(func() -> void: _hear(_rub))
	page.finished.connect(_finish)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = _sheet.get_texture()
	paint.roughness = 0.8
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	paint.emission_enabled = true
	paint.emission_texture = _sheet.get_texture()
	paint.emission_energy_multiplier = 0.15
	var face := PlaneMesh.new()
	face.size = PAGE
	face.material = paint
	part(face, Vector3(0, 0.0046, 0), _board)
	var pieces: Array[Array] = [[Blocks.box_mesh(Vector3(0.4, 0.002, 0.012), "#1f3f94 r0.8"), Vector3(0, 0.0068, -0.226)]]
	for side: float in [-1.0, 1.0]: # The vellum's edge goes round the page and not under it, where the two would flicker.
		pieces.append([Blocks.box_mesh(Vector3(0.004, 0.005, PAGE.y + 0.008), "#d2c39c r0.95"), Vector3(side * (PAGE.x / 2.0 + 0.001), 0.0025, 0)])
		pieces.append([Blocks.box_mesh(Vector3(PAGE.x, 0.0049, 0.004), "#d2c39c r0.95"), Vector3(0, 0.00245, side * (PAGE.y / 2.0 + 0.001))])
	part(Ironwork.join(pieces), Vector3.ZERO, _board)
	_quill = pivot(Vector3.ZERO, _board)
	var vane := PackedVector2Array([Vector2(0.0, 0.09), Vector2(0.012, 0.11), Vector2(0.018, 0.16), Vector2(0.015, 0.22), Vector2(0.004, 0.262), Vector2(-0.003, 0.25), Vector2(-0.007, 0.2), Vector2(-0.006, 0.13)])
	var feather := Transform3D(Basis.from_euler(Vector3(0.55, 0.0, -0.62)), Vector3.ZERO)
	part(Ironwork.join([[Shapes.prism(vane, 0.001, Blocks.material("#e4e0d4 r0.9")), feather], [Ironwork.rod(Vector3(0, 0.004, 0), Vector3(0.001, 0.25, 0), 0.0021, "#d8cfae r0.5", 6), feather], [Ironwork.rod(Vector3.ZERO, Vector3(0, 0.012, 0), 0.0013, "#1a120c r0.5", 5), feather]]), Vector3.ZERO, _quill)
	_stone = pivot(Vector3.ZERO, _board) # A dog's tooth of agate on a handle, for gold
	part(Ironwork.join([[Shapes.sphere(Vector3(0.009, 0.02, 0.009), Blocks.material("#7d5a3a r0.1"), 10), Transform3D(Basis.from_euler(Vector3(0.5, 0, -0.5)), Vector3(0, 0.009, 0))], [Ironwork.rod(Vector3(0.005, 0.02, 0.006), Vector3(0.07, 0.13, 0.075), 0.0055, "#33231a r0.5"), Vector3.ZERO], [Ironwork.rod(Vector3(0.004, 0.015, 0.005), Vector3(0.012, 0.032, 0.013), 0.0066, "#a8843f r0.32 m0.9"), Vector3.ZERO]]), Vector3.ZERO, _stone)
	_rest()
	# The candle at the window
	var top := Vector3(0.46, 1.283, 0.1)
	part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.008, 0.01), Vector2(0.005, 0.03), Vector2(0, 0.05)]), Blocks.material("#ffc477 g3"), 8), top)
	_light = lamp(top + Vector3(-0.05, 0.08, 0.16), Color("ffb56b"), 0.8, 3.6)
	_scratch = loop("loop_cathedral_school_quill", SPOT, -10.0, 6.0)
	_rub = loop("loop_cathedral_school_rub", SPOT, -10.0, 6.0)
	var normal := _board.basis * Vector3.UP
	_station = station("Finish the page", HINT, Vector3(PAGE.x, 0.09, PAGE.y), SPOT + normal * 0.03, SPOT + normal * 0.62, SPOT)
	_station.basis = _board.basis
	_station.view.transform = Transform3D(Basis.looking_at(Vector3.DOWN, Vector3.FORWARD), Vector3(0, 0.62, 0.0))
	_station.field_of_view = 46.0
	_station.wants_mouse = true
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_station.pressed.connect(_on_pressed)
	set_process(false)
	var here := Cathedral.of(self)
	if here != null:
		here.news.connect(func(what: StringName, about: Dictionary) -> void:
			if what == &"school_pigment":
				_tint(int(about.color)))


func _tint(color: int) -> void:
	page.field = clampi(color, -1, 2)
	page.queue_redraw()


func _begin() -> void:
	_is_down = false
	_was = Vector2.INF
	set_process(true)
	if page.signed:
		_station.say_hint("[Esc]  Step away")
		Captions.say(self, CathedralSchoolKit.words().scribe.done, 5.0)
	else:
		Captions.say(self, CathedralSchoolKit.words().scribe.begin, 6.0)


func _end() -> void:
	set_process(false)
	_scratch.stop()
	_rub.stop()
	_rest()


func _rest() -> void:
	_quill.position = Vector3(0.225, 0.004, 0.02)
	_quill.visible = true
	_stone.visible = true
	_stone.position = Vector3(0.23, 0.004, -0.13)


func _finish() -> void:
	sound("cathedral_school_done", SPOT, -6.0)
	Captions.say(self, CathedralSchoolKit.words().scribe.finish, 5.0)
	Cathedral.keep(self, "scribe")
	_station.say_hint("[Esc]  Step away")


func _hear(what: AudioStreamPlayer3D) -> void:
	_quiet = 0.14
	if not what.playing:
		what.play()


## The point of the tool at a place on the page, in its dots.
func touch(at: Vector2, is_pressed: bool) -> void:
	_at = at.clamp(Vector2.ZERO, CathedralSchoolPage.SHEET)
	if is_pressed and not page.signed:
		page.draw_pen(_was if _was != Vector2.INF else _at, _at)
	_was = _at if is_pressed else Vector2.INF
	_show_tool(is_pressed)


func _show_tool(is_pressed: bool) -> void:
	var gilding := CathedralSchoolPage.INITIAL.grow(30).has_point(_at)
	var point := (_at / CathedralSchoolPage.SHEET - Vector2(0.5, 0.5)) * PAGE
	_quill.visible = not gilding
	_stone.visible = gilding
	(_stone if gilding else _quill).position = Vector3(point.x, 0.0052 if is_pressed else 0.014, point.y)


func _process(delta: float) -> void:
	_quiet -= delta
	if _quiet <= 0.0:
		_scratch.stop()
		_rub.stop()
	var stick := _station.stick()
	if stick != Vector2.ZERO:
		touch(_at + stick * STICK_SPEED * delta, _station.is_held())
	_light.light_energy = 0.8 + 0.05 * sin(Time.get_ticks_msec() * 0.011) * sin(Time.get_ticks_msec() * 0.0043)


func _on_pressed(event: InputEvent) -> void:
	var mouse := event as InputEventMouse
	if mouse == null:
		return
	var click := event as InputEventMouseButton
	if click != null:
		if click.button_index != MOUSE_BUTTON_LEFT:
			return
		_is_down = click.pressed
	var at := CathedralSchoolKit.pointed(_board, mouse.position)
	if at != Vector3.INF:
		touch((Vector2(at.x, at.z) / PAGE + Vector2(0.5, 0.5)) * CathedralSchoolPage.SHEET, _is_down)


func capture() -> Dictionary:
	return {"done": page.signed, "ink": Marshalls.raw_to_base64(page.written), "gold": Marshalls.raw_to_base64(page.gold), "field": page.field}


func restore(state: Dictionary) -> void:
	page.field = clampi(int(state.get("field", -1)), -1, 2)
	if bool(state.get("done", false)):
		page.finish()
		return
	for kept: Array in [["ink", page.written], ["gold", page.gold]]:
		var bits := Marshalls.base64_to_raw(String(state.get(kept[0], "")))
		var now: PackedByteArray = kept[1]
		if bits.size() == now.size():
			if kept[0] == "ink":
				page.written = bits
			else:
				page.gold = bits
	page.is_inked = CathedralSchoolPage.share(page.written) >= 1.0
	page.is_gilded = CathedralSchoolPage.share(page.gold) >= 1.0
	page.queue_redraw()
