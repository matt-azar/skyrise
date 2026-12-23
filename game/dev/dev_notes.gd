class_name DevNotes
extends Node
## Dev mode: point at anything and leave a note about it.
##
## N or F1 starts pointing. The thing under the crosshair is outlined and named.
## Click writes a note, the wheel reaches things behind, and clicking a pinned
## note edits it. F1 also works at a computer, where the mouse points.

enum Mode {OFF, POINTING, WRITING}

const ORANGE := Color(1.0, 0.62, 0.2)
const PIN_PIXELS := 40.0

var mode := Mode.OFF
var store := NoteStore.new()
var picker: ScenePicker
var hits: Array[ScenePicker.Hit] = []
## Which of `hits` is chosen. The wheel changes it.
var depth := 0

var _game: Game
var _pins: Array[Dictionary] = []
var _pin_root := Node3D.new()
var _outline := MeshInstance3D.new()
var _lines := ImmediateMesh.new()
var _draft: Dictionary = {}
var _was_paused := false
var _mouse_before := Input.MOUSE_MODE_CAPTURED
var _layer := CanvasLayer.new()
var _hint := Label.new()
var _name_label := Label.new()
var _panel := PanelContainer.new()
var _panel_title := Label.new()
var _delete := Button.new()
## The box the note is typed in.
var text := TextEdit.new()


func _ready() -> void:
	_game = get_parent() as Game
	picker = ScenePicker.new(_game)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_interface()
	_show_mode()
	store.sync()


func _input(event: InputEvent) -> void:
	match mode:
		Mode.OFF:
			var key := event as InputEventKey
			if key != null and key.pressed and not key.echo and not get_tree().paused:
				var letter := key.physical_keycode == KEY_N and _game.player.station == null
				if letter or key.physical_keycode == KEY_F1:
					start_pointing()
					get_viewport().set_input_as_handled()
		Mode.POINTING:
			_point_input(event)
		Mode.WRITING:
			var key := event as InputEventKey
			if key == null or not key.pressed:
				return
			if key.keycode == KEY_ESCAPE:
				cancel()
				get_viewport().set_input_as_handled()
			elif key.keycode in [KEY_ENTER, KEY_KP_ENTER] and not key.shift_pressed:
				save()
				get_viewport().set_input_as_handled()


func _physics_process(_delta: float) -> void:
	# Testing every building is slow, so point ten times a second.
	if mode == Mode.POINTING and Engine.get_physics_frames() % 6 == 0:
		_look()


func start_pointing() -> void:
	mode = Mode.POINTING
	depth = 0
	_load_pins()
	_look()
	_show_mode()


func cancel() -> void:
	if mode == Mode.WRITING:
		_stop_writing()
	mode = Mode.OFF
	_show_mode()


## Opens the text box for whatever is chosen, or for a note already pinned there.
func begin_note() -> void:
	var pinned := _pin_under_pointer()
	if not pinned.is_empty():
		_draft = pinned
		_start_writing()
		return
	_draft = _describe()
	mode = Mode.WRITING # Ignore clicks while the pictures are taken.
	var freeze := get_tree()
	_was_paused = freeze.paused
	freeze.paused = true
	_layer.hide()
	_game.hud.hide()
	_pin_root.hide()
	_draft["pictures"] = []
	await _photograph("marked")
	_outline.hide()
	await _photograph("clean")
	_layer.show()
	_game.hud.show()
	freeze.paused = _was_paused
	_start_writing()


func save() -> void:
	var words := text.text.strip_edges()
	if words.is_empty():
		cancel()
		return
	_draft["text"] = words
	if _draft.id == "":
		_draft.id = store.next_id()
		_draft.written = Time.get_datetime_string_from_system(true) + "Z"
		for picture: Dictionary in _draft.pictures:
			store.write_picture(_draft.id, picture.name, picture.image)
		_draft.pictures = _draft.pictures.map(
				func(picture: Dictionary) -> String: return picture.name + ".jpg")
	else:
		_draft["edited"] = Time.get_datetime_string_from_system(true) + "Z"
	var saved := store.write(_draft)
	store.sync()
	var id: String = _draft.id
	cancel()
	_flash("Saved note %s" % id if saved else "Could not save the note")


## Keeps the file, so a note deleted by mistake can be brought back.
func delete() -> void:
	_draft["status"] = "deleted"
	store.write(_draft)
	store.sync()
	var id: String = _draft.id
	cancel()
	_flash("Deleted note %s" % id)


func chosen() -> ScenePicker.Hit:
	return hits[mini(depth, hits.size() - 1)] if not hits.is_empty() else null


func _point_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	var button := event as InputEventMouseButton
	var again := key != null and key.pressed and not key.echo \
			and key.physical_keycode in [KEY_N, KEY_F1]
	if again or event.is_action_pressed(&"pause") or event.is_action_pressed(&"leave"):
		cancel()
	elif button != null and button.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if button.pressed:
			var step := 1 if button.button_index == MOUSE_BUTTON_WHEEL_UP else -1
			depth = clampi(depth + step, 0, maxi(hits.size() - 1, 0))
	elif event.is_action_pressed(&"interact"):
		begin_note()
	elif button == null and (key == null or _game.player.station == null):
		return # Walking and looking still work.
	get_viewport().set_input_as_handled()


func _look() -> void:
	var camera := get_viewport().get_camera_3d()
	var at := _pointer()
	var before := hits[0].thing if not hits.is_empty() and is_instance_valid(hits[0].thing) else null
	hits = picker.pick(camera.project_ray_origin(at), camera.project_ray_normal(at))
	if not hits.is_empty() and hits[0].thing != before:
		depth = 0
	var pinned := _pin_under_pointer()
	var hit := chosen()
	_outline.visible = hit != null and pinned.is_empty()
	if not pinned.is_empty():
		_name_label.text = "Note %s\n%s" % [pinned.id, pinned.text]
	elif hit == null:
		_name_label.text = "Sky"
	else:
		_draw_outline(hit)
		_name_label.text = hit.title
		if depth > 0:
			_name_label.text += "\nbehind " + hits[0].title


## The crosshair, or the mouse at a computer.
func _pointer() -> Vector2:
	if _game.player.station != null and _game.player.station.wants_mouse:
		return get_viewport().get_mouse_position()
	return get_viewport().get_visible_rect().size / 2.0


## Everything needed to find this place again and know what was meant.
func _describe() -> Dictionary:
	var camera := get_viewport().get_camera_3d()
	var level := _game.floors.level if _game.floors.level != 0 else _game.elevator.level
	var up := Vector3.UP * Building.elevation(level)
	var hit := chosen()
	var stop := Building.stop_at(level)
	var angles := camera.global_rotation_degrees
	var pointer := _pointer() / get_viewport().get_visible_rect().size
	var note := {
		"id": "",
		"status": "open",
		"text": "",
		"written": "",
		"level": level,
		"floor": stop.floor,
		"room": picker.room_at(_game.player.global_position),
		"riding": _game.elevator.destination != 0,
		"target": {"title": "Sky", "kind": "sky"},
		"point": null,
		"camera": {
			"at": ScenePicker._list(camera.global_position - up),
			"yaw": snappedf(angles.y, 0.01),
			"pitch": snappedf(angles.x, 0.01),
			"fov": camera.fov,
			"pointer": [snappedf(pointer.x, 0.001), snappedf(pointer.y, 0.001)],
		},
		"in_front": [],
		"version": _version(),
	}
	if _game.player.station != null:
		note["station"] = _game.player.station.station_key()
	if hit != null:
		note["target"] = {"title": hit.title}.merged(hit.about)
		note["target"]["room"] = picker.room_at(hit.point)
		note["target"]["distance"] = snappedf(hit.distance, 0.01)
		note["point"] = ScenePicker._list(hit.point - up)
		for i: int in mini(depth, hits.size() - 1):
			note["in_front"].append(hits[i].title)
	return note


## The commit being played, with "-dirty" if files have changed since.
func _version() -> String:
	var output: Array = []
	var root := ProjectSettings.globalize_path("res://")
	if OS.execute("git", ["-C", root, "describe", "--always", "--dirty"], output) != 0:
		return "unknown"
	return String(output[0]).strip_edges()


func _photograph(picture_name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_draft.pictures.append({"name": picture_name, "image": get_viewport().get_texture().get_image()})


func _start_writing() -> void:
	mode = Mode.WRITING
	_was_paused = get_tree().paused
	_mouse_before = Input.mouse_mode
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var place := "Level %s" % Building.stop_at(int(_draft.level)).label
	var room := String(_draft.target.get("room", _draft.room))
	if not room.is_empty():
		place += ", " + room.capitalize()
	_panel_title.text = "%s\n%s" % [_draft.target.title, place]
	text.text = _draft.text
	_delete.visible = _draft.id != ""
	_show_mode()
	text.grab_focus()
	text.set_caret_line(text.get_line_count() - 1)
	text.set_caret_column(text.get_line(text.get_line_count() - 1).length())


func _stop_writing() -> void:
	get_tree().paused = _was_paused
	Input.mouse_mode = _mouse_before
	text.release_focus()


func _load_pins() -> void:
	for child: Node in _pin_root.get_children():
		child.free()
	var level := _game.floors.level if _game.floors.level != 0 else _game.elevator.level
	_pins = store.open_on(level)
	for note: Dictionary in _pins:
		var pin := Label3D.new()
		pin.text = "● " + String(note.text).get_slice("\n", 0).left(40)
		pin.font_size = 40
		pin.modulate = ORANGE
		pin.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		pin.no_depth_test = true
		pin.fixed_size = true
		pin.pixel_size = 0.0007
		_pin_root.add_child(pin)
		pin.global_position = _pin_position(note)


## Where a note's pin floats. Far things and the sky are pinned along the view.
func _pin_position(note: Dictionary) -> Vector3:
	var up := Vector3.UP * Building.elevation(int(note.level))
	if note.point is Array:
		return Vector3(note.point[0], note.point[1], note.point[2]) + up
	var view: Dictionary = note.camera
	var way := Basis.from_euler(Vector3(deg_to_rad(view.pitch), deg_to_rad(view.yaw), 0)) * Vector3.FORWARD
	return Vector3(view.at[0], view.at[1], view.at[2]) + up + way * 1000.0


func _pin_under_pointer() -> Dictionary:
	var camera := get_viewport().get_camera_3d()
	var nearest := PIN_PIXELS
	var result: Dictionary = {}
	for note: Dictionary in _pins:
		var at := _pin_position(note)
		if camera.is_position_behind(at):
			continue
		var away := camera.unproject_position(at).distance_to(_pointer())
		if away < nearest:
			nearest = away
			result = note
	return result


func _draw_outline(hit: ScenePicker.Hit) -> void:
	_outline.global_transform = hit.frame
	var box := hit.box.grow(0.01 + hit.distance * 0.001)
	_lines.clear_surfaces()
	_lines.surface_begin(Mesh.PRIMITIVE_LINES)
	for i: int in 8:
		for bit: int in [1, 2, 4]:
			if i & bit == 0:
				_lines.surface_add_vertex(_corner(box, i))
				_lines.surface_add_vertex(_corner(box, i | bit))
	_lines.surface_end()


func _corner(box: AABB, i: int) -> Vector3:
	return box.position + box.size * Vector3(i & 1, (i >> 1) & 1, (i >> 2) & 1)


func _flash(message: String) -> void:
	_hint.text = message
	await get_tree().create_timer(2.5).timeout
	_show_mode()


func _show_mode() -> void:
	_outline.visible = mode == Mode.POINTING
	_pin_root.visible = mode == Mode.POINTING
	_name_label.visible = mode == Mode.POINTING
	_panel.visible = mode == Mode.WRITING
	match mode:
		Mode.OFF:
			_hint.text = "DEV   N  note"
		Mode.POINTING:
			_hint.text = "DEV   Click  write     Wheel  reach behind     Esc  stop"
		Mode.WRITING:
			_hint.text = "DEV   Enter  save     Shift+Enter  new line     Esc  cancel"


func _build_interface() -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = ORANGE
	material.no_depth_test = true
	material.disable_fog = true
	_outline.mesh = _lines
	_outline.material_override = material
	_outline.top_level = true
	_outline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_outline.extra_cull_margin = 10000.0
	add_child(_outline)
	add_child(_pin_root)
	_layer.layer = 10
	add_child(_layer)
	_hint.position = Vector2(24, 18)
	_hint.modulate = Color(ORANGE, 0.8)
	_style(_hint, 20)
	_layer.add_child(_hint)
	_name_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_name_label.set_anchor(SIDE_TOP, 0.62)
	_name_label.set_anchor(SIDE_BOTTOM, 0.62)
	_name_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.modulate = ORANGE
	_style(_name_label, 26)
	_layer.add_child(_name_label)
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.05, 0.06, 0.08, 0.95)
	back.border_color = ORANGE
	back.border_width_top = 3
	_panel.add_theme_stylebox_override("panel", back)
	_layer.add_child(_panel)
	var margin := MarginContainer.new()
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	_panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	margin.add_child(column)
	_style(_panel_title, 24)
	column.add_child(_panel_title)
	text.custom_minimum_size = Vector2(720, 200)
	text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	text.placeholder_text = "What should change here?"
	text.add_theme_font_size_override("font_size", 24)
	column.add_child(text)
	var row := HBoxContainer.new()
	column.add_child(row)
	_add_button(row, "Save", save)
	_add_button(row, "Cancel", cancel)
	_delete.text = "Delete note"
	_delete.pressed.connect(delete)
	_delete.add_theme_font_size_override("font_size", 22)
	row.add_child(_delete)


func _add_button(row: HBoxContainer, label: String, action: Callable) -> void:
	var button := Button.new()
	button.text = label
	button.add_theme_font_size_override("font_size", 22)
	button.pressed.connect(action)
	row.add_child(button)


func _style(label: Label, size: int) -> void:
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
