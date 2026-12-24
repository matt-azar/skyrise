class_name SecurityWatch
extends ScreenStation
## The large screen of the watch desk: floors on the left, the picture on the
## right. Drag or press the arrows to turn a camera, roll the wheel to zoom.

const WIDE := Vector2(960, 600)
const DARK := Color("0a1212")
const AMBER := Color("e0a040")
const INK := Color("cfdcd4")
const DIM := Color("5f726c")
const TOUR := 6.0 # Seconds on each camera.
const TURN := 30.0 # Degrees a second.

var net: SecurityNet
var picture := SecurityPicture.new()
var chosen := -1
var is_touring := false

var _floors := VBoxContainer.new()
var _scroll := ScrollContainer.new()
var _rooms := HFlowContainer.new()
var _title: Label
var _when: Label
var _clock: Label
var _tour: Button
var _groups: Array[Dictionary] = [] # Each floor's title, first camera and count.
var _held := false
var _wait := 0.0
var _second := -1


func _init() -> void:
	super()
	prompt = "Watch the building"
	hint = "Arrows or drag to look around     Wheel to zoom     [ and ] change camera"
	screen_size = Vector2(1.12, 0.7)
	pixels = Vector2i(1440, 900)
	view_distance = 0.6


func _ready() -> void:
	net = SecurityNet.of(self)
	super()
	net.loaded.connect(func() -> void: net.when_unpacked([maxi(net.index_of("lobby/hall"), 0)], _show_first))


func _show_first() -> void:
	if chosen < 0:
		show_camera(maxi(net.index_of("lobby/hall"), 0))
		if player == null:
			viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func _make_interface() -> Control:
	var page := ColorRect.new()
	page.color = DARK
	page.size = Vector2(pixels)
	page.theme = SkyLook.theme()
	page.add_child(_heading("SKYRISE  BUILDING SECURITY", Vector2(24, 14), 30, AMBER))
	_clock = _heading("", Vector2(1130, 14), 30, AMBER)
	page.add_child(_clock)
	_scroll.position = Vector2(20, 64)
	_scroll.size = Vector2(420, 816)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(_scroll)
	_floors.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_floors.add_theme_constant_override("separation", 3)
	_scroll.add_child(_floors)
	_list_floors()
	picture.host = self
	picture.position = Vector2(460, 64)
	picture.size = WIDE
	picture.gui_input.connect(_on_picture)
	page.add_child(picture)
	_title = _heading("", Vector2(476, 74), 30, INK)
	_when = _heading("", Vector2(476, 624), 24, INK)
	for label: Label in [_title, _when]:
		label.add_theme_stylebox_override("normal", SkyLook.box(Color(DARK, 0.72), 3, 10, 2))
		page.add_child(label)
	_rooms.position = Vector2(460, 676)
	_rooms.size = Vector2(WIDE.x, 150)
	_rooms.add_theme_constant_override("h_separation", 5)
	_rooms.add_theme_constant_override("v_separation", 5)
	page.add_child(_rooms)
	var foot := HBoxContainer.new()
	foot.position = Vector2(460, 842)
	foot.add_theme_constant_override("separation", 8)
	page.add_child(foot)
	foot.add_child(_push("Previous", step.bind(-1)))
	foot.add_child(_push("Next", step.bind(1)))
	_tour = _push("Tour the building", tour)
	foot.add_child(_tour)
	foot.add_child(_push("Print this picture", print_picture))
	return page


func _heading(text: String, at: Vector2, size: int, color: Color) -> Label:
	var label := SkyLook.label(text, size, color, "terminal")
	label.position = at
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _push(text: String, action: Callable, size := 22) -> Button:
	var made := Button.new()
	made.text = text
	made.focus_mode = Control.FOCUS_NONE
	made.add_theme_font_override("font", Lettering.font("terminal"))
	made.add_theme_font_size_override("font_size", size)
	made.alignment = HORIZONTAL_ALIGNMENT_LEFT
	made.clip_text = false
	for state: Array in [["normal", Color("16211f")], ["hover", Color("28403a")], ["pressed", Color("38584f")], ["disabled", AMBER.darkened(0.55)]]:
		made.add_theme_stylebox_override(state[0], SkyLook.box(state[1], 3, 10, 3))
	made.add_theme_color_override("font_color", INK)
	made.add_theme_color_override("font_disabled_color", Color("ffe7bd"))
	made.pressed.connect(func() -> void:
		Sounds.play(self, "click", Vector3.ZERO, -14.0)
		action.call())
	return made


func _list_floors() -> void:
	for i: int in net.cameras.size():
		var camera := net.cameras[i]
		var title := SecurityNet.title_of(camera)
		if _groups.is_empty() or _groups[-1].title != title:
			_groups.append({"title": title, "first": i, "count": 1})
		else:
			_groups[-1].count += 1
	# The top of the building at the top of the list.
	for i: int in range(_groups.size() - 1, -1, -1):
		var line := _push(_groups[i].title, show_camera.bind(int(_groups[i].first)), 21)
		line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		line.custom_minimum_size = Vector2(400, 0)
		_groups[i]["line"] = line
		_floors.add_child(line)


func show_camera(index: int) -> void:
	var before := _group_of(chosen)
	chosen = index
	picture.show_camera(index)
	var group := _group_of(index)
	if group != before or _rooms.get_child_count() == 0:
		if before >= 0:
			(_groups[before].line as Button).disabled = false
		(_groups[group].line as Button).disabled = true
		_scroll.ensure_control_visible.call_deferred(_groups[group].line as Control)
		for old: Node in _rooms.get_children():
			_rooms.remove_child(old)
			old.queue_free()
		for i: int in int(_groups[group].count):
			_rooms.add_child(_push(net.cameras[int(_groups[group].first) + i].name, show_camera.bind(int(_groups[group].first) + i), 20))
	for i: int in _rooms.get_child_count():
		(_rooms.get_child(i) as Button).disabled = int(_groups[group].first) + i == index
	_title.text = "%03d  %s" % [index + 1, String(net.cameras[index].name).to_upper()]
	_when.text = _when_text(index)
	if player != null:
		net.watch(index)


func _group_of(index: int) -> int:
	for i: int in _groups.size():
		if index >= int(_groups[i].first) and index < int(_groups[i].first) + int(_groups[i].count):
			return i
	return -1


func _when_text(index: int) -> String:
	if not picture.has_signal_now():
		return "NO SIGNAL"
	if net.is_live(index) and net.body_of(index) != null:
		return "LIVE"
	var taken := Cctv.taken(net.cameras[index].floor)
	if taken <= 0.0:
		return "NOBODY THERE"
	var zone := int(Time.get_time_zone_from_system().bias) * 60
	var then := Time.get_datetime_dict_from_unix_time(int(taken) + zone)
	return "AS YOU LEFT IT, %s %d, %d:%02d %s" % [SkyOS.MONTHS.get_slice(" ", int(then.month) - 1).to_upper(), then.day,
			(int(then.hour) + 11) % 12 + 1, then.minute, "AM" if int(then.hour) < 12 else "PM"]


func step(by: int) -> void:
	show_camera(posmod(chosen + by, net.cameras.size()))


## Goes through every camera by itself until stopped.
func tour() -> void:
	is_touring = not is_touring
	_tour.text = "Stop the tour" if is_touring else "Tour the building"
	_wait = TOUR


## Puts what is on the screen on paper, in the player's hands.
func print_picture() -> void:
	if not picture.has_signal_now() or player == null:
		return
	var sheet: Image
	if DisplayServer.get_name() == "headless": # Nothing is drawn in tests.
		sheet = Image.create_empty(pixels.x, pixels.y, false, Image.FORMAT_RGB8)
	else:
		sheet = viewport.get_texture().get_image()
	var cut := sheet.get_region(Rect2i(Vector2i(picture.position), Vector2i(WIDE)))
	var held := SecurityPrintout.from_data(SecurityPrintout.data_of(cut, net.cameras[chosen]))
	Sounds.play(self, "copier_feed", Vector3(0.8, -0.3, 0), -4.0)
	Hands.of(player).take(held)


func _on_picture(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		match (event as InputEventMouseButton).button_index:
			MOUSE_BUTTON_LEFT:
				_held = event.pressed
			MOUSE_BUTTON_WHEEL_UP:
				picture.magnify(1.12)
			MOUSE_BUTTON_WHEEL_DOWN:
				picture.magnify(1.0 / 1.12)
	elif event is InputEventMouseMotion and _held:
		picture.look(-(event as InputEventMouseMotion).relative * 0.06)


func _station_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).physical_keycode:
			KEY_BRACKETLEFT:
				step(-1)
				return
			KEY_BRACKETRIGHT:
				step(1)
				return
	super(event)


func _begin() -> void:
	super()
	if chosen < 0:
		show_camera(maxi(net.index_of("lobby/hall"), 0))
	else:
		show_camera(chosen)


func _finish() -> void:
	is_touring = false
	_held = false
	if _tour != null:
		_tour.text = "Tour the building"
	net.watch(-1)
	super()


func _process(delta: float) -> void:
	if player == null:
		return
	var now := int(Time.get_unix_time_from_system())
	if now != _second:
		_second = now
		_clock.text = Time.get_time_string_from_system()
	var push := Input.get_vector(&"left", &"right", &"forward", &"back")
	if push != Vector2.ZERO:
		picture.look(push * TURN * delta)
	if is_touring:
		_wait -= delta
		picture.look(Vector2(3.0 * delta, 0))
		if _wait <= 0.0:
			_wait = TOUR
			step(1)
