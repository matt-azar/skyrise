class_name SkyOS
extends Control
## The desktop on every computer in the building: start-up screen, icons,
## windows and taskbar.
##
## Who uses a computer is in data/skyos/profiles.json, and the programs are in
## data/skyos/programs.json. What the player does is kept in the save's
## "stations" section: the note as plain text under the computer's own key, and
## everything else in a dictionary under that key with "/SkyOS" added.

## Ask for a sound from art/sounds.
signal sounded(id: String, volume_db: float, pitch: float)
signal switched_off

const DATA := "res://data/skyos/"
const TASKBAR := 50.0
const ICON_CELL := Vector2(116, 104)
const MONTHS := "Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec"
const DAYS := "Sun Mon Tue Wed Thu Fri Sat"

static var _files: Dictionary[String, Dictionary] = {}

## The user's id in profiles.json.
var user := "guest"
var profile: Dictionary = {}
## The computer's key in the save.
var key := ""
## A place in the building for programs that need one, such as the cameras.
var host: Node3D
var in_use := false
var windows: Dictionary[String, SkyWindow] = {}
var active: SkyWindow

var _wallpaper := SkyWallpaper.new()
var _desk := Control.new()
var _bar := PanelContainer.new()
var _tabs := HBoxContainer.new()
var _time: Label
var _day: Label
var _menu: PanelContainer
var _start: Button
var _splash: Control
var _minute := -1


## A file from data/skyos, read once.
static func read(file: String) -> Dictionary:
	if not _files.has(file):
		_files[file] = Building.read_json(DATA + file + ".json")
	return _files[file]


## Whose computer this is, from its place in the building, such as
## "office/CornerComputer".
static func user_at(place: String) -> String:
	var people := read("profiles")
	for id: String in people:
		if (people[id] as Dictionary).get("at", "") == place:
			return id
	return "guest"


## The entries of a content file one user can see: their own, those of
## their team and company, and everybody's.
static func shared_with(file: String, id: String) -> Array[Dictionary]:
	var content := read(file)
	var about: Dictionary = read("profiles").get(id, {})
	var found: Array[Dictionary] = []
	for group: String in [id, about.get("team", ""), about.get("company", ""), "everyone"]:
		if not group.is_empty():
			found.append_array(content.get(group, []))
	return found


## What the screen shows while nobody has used the computer yet.
static func make_sign_in(id: String, area: Vector2) -> Control:
	var about: Dictionary = read("profiles").get(id, {})
	var back := SkyWallpaper.new()
	back.seed_number = int(about.get("sky", 1))
	back.size = area
	back.theme = SkyLook.theme()
	var words := VBoxContainer.new()
	words.add_child(SkyLook.label(about.get("name", "Guest"), 54))
	words.add_child(SkyLook.label(about.get("job", ""), 28, SkyLook.AMBER, SkyLook.PLAIN))
	words.position = Vector2(70, area.y - 210)
	back.add_child(words)
	var logo := make_logo(34)
	logo.position = Vector2(70, 56)
	back.add_child(logo)
	return back


static func make_logo(height: float) -> Control:
	var made := Control.new()
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.custom_minimum_size = Vector2(height * 3.1, height)
	made.draw.connect(func() -> void:
		paint_mark(made, Vector2.ZERO, height)
		SkyLook.write(made, "SkyOS", Vector2(height * 1.05, -height * 0.13), height * 4, int(height), SkyLook.INK))
	return made


## Three towers, the middle one lit.
static func paint_mark(on: CanvasItem, at: Vector2, height: float) -> void:
	var wide := height * 0.22
	for i: int in 3:
		var tall := height * [0.6, 1.0, 0.76][i] as float
		on.draw_rect(Rect2(at + Vector2(i * wide * 1.35, height - tall), Vector2(wide, tall)),
				SkyLook.AMBER if i == 1 else SkyLook.DIM)


static func clock_text() -> String:
	var now := Time.get_datetime_dict_from_system()
	return "%d:%02d %s" % [(int(now.hour) + 11) % 12 + 1, now.minute, "AM" if int(now.hour) < 12 else "PM"]


static func day_text() -> String:
	var now := Time.get_datetime_dict_from_system()
	return "%s, %s %d" % [DAYS.get_slice(" ", now.weekday), MONTHS.get_slice(" ", int(now.month) - 1), now.day]


## "10-16 17:42" as "Oct 16, 5:42 PM".
static func date_text(stamp: String) -> String:
	var hour := stamp.substr(6, 2).to_int()
	return "%s %d, %d:%s %s" % [MONTHS.get_slice(" ", stamp.substr(0, 2).to_int() - 1), stamp.substr(3, 2).to_int(),
			(hour + 11) % 12 + 1, stamp.substr(9, 2), "AM" if hour < 12 else "PM"]


static func stamp_now() -> String:
	var now := Time.get_datetime_dict_from_system()
	return "%02d-%02d %02d:%02d" % [now.month, now.day, now.hour, now.minute]


func set_up(new_user: String, new_key: String, new_host: Node3D, area: Vector2) -> void:
	user = new_user
	profile = read("profiles").get(user, {})
	key = new_key
	host = new_host
	size = area


func _ready() -> void:
	theme = SkyLook.theme()
	clip_contents = true
	_wallpaper.seed_number = int(profile.get("sky", 1))
	add_child(_wallpaper)
	_wallpaper.size = size
	show_wallpaper()
	_make_icons()
	add_child(_desk)
	_desk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_desk.clip_contents = true
	_desk.size = size - Vector2(0, TASKBAR)
	_make_taskbar()
	_make_menu()
	tick()
	var last := String(memory("desk").get("last", ""))
	var known := programs().has(last)
	open(last if known else String(profile.get("start", "notes")))


## The programs this user has, by id, in the order they are listed.
func programs() -> Dictionary:
	var result := {}
	var all := read("programs")
	for id: String in all:
		var only: Array = all[id].get("only", [])
		if only.is_empty() or user in only:
			result[id] = all[id]
	return result


## What a program keeps in the save on this computer. Change it in place.
func memory(id: String) -> Dictionary:
	var all: Dictionary = Save.section("stations").get_or_add(key + "/SkyOS", {})
	return all.get_or_add(id, {})


## The text in Notes, kept as it was before there was anything else here.
func note() -> String:
	var kept: Variant = Save.section("stations").get(key, "")
	return kept if kept is String else ""


func keep_note(text: String) -> void:
	Save.section("stations")[key] = text


func sound(id: String, volume_db := 0.0, pitch := 1.0) -> void:
	sounded.emit(id, volume_db, pitch)


## Opens a program, or brings it forward. [param what] is passed to it.
func open(id: String, what := {}) -> SkyProgram:
	var all := programs()
	if not all.has(id):
		return null
	_menu.hide()
	if windows.has(id):
		_bring_forward(windows[id])
	else:
		var program := (load("res://game/skyos/programs/%s.gd" % id) as GDScript).new() as SkyProgram
		program.os = self
		program.id = id
		var made := SkyWindow.new(program, all[id])
		program.window = made
		windows[id] = made
		_desk.add_child(made)
		var room := _desk.size - made.size
		var step := Vector2(34, 30) * ((windows.size() - 1) % 5)
		made.position = (room * Vector2(0.62, 0.35) + step).clamp(Vector2.ZERO, room.max(Vector2.ZERO))
		made.close_wanted.connect(close.bind(id))
		made.hide_wanted.connect(_hide_window.bind(made))
		program._build()
		if in_use:
			program._wake()
		_bring_forward(made)
	if not what.is_empty():
		windows[id].program._show(what)
	return windows[id].program


func close(id: String) -> void:
	if not windows.has(id):
		return
	var gone := windows[id]
	windows.erase(id)
	if gone.visible and in_use:
		gone.program._rest()
	_desk.remove_child(gone)
	gone.queue_free()
	if active == gone:
		active = null
	_bring_next()


func set_wallpaper(photo: String) -> void:
	memory("desk")["wallpaper"] = photo
	show_wallpaper()


func show_wallpaper() -> void:
	var photo := String(memory("desk").get("wallpaper", ""))
	_wallpaper.photo = load(photo) as Texture2D if ResourceLoader.exists(photo) else null


## Somebody sat down. Programs only run between this and `rest`.
func wake() -> void:
	in_use = true
	process_mode = Node.PROCESS_MODE_INHERIT
	tick()
	for id: String in windows:
		if windows[id].visible:
			windows[id].program._wake()
	if active != null:
		active.program._take_keys()


func rest() -> void:
	in_use = false
	_menu.hide()
	_end_start_up()
	for id: String in windows:
		if windows[id].visible:
			windows[id].program._rest()
	process_mode = Node.PROCESS_MODE_DISABLED


## Covers the desktop for a moment. Any click or key gets past it.
func start_up(seconds: float) -> void:
	_splash = ColorRect.new()
	(_splash as ColorRect).color = SkyLook.NIGHT
	_splash.size = size
	add_child(_splash)
	var logo := make_logo(72)
	logo.position = size / 2.0 - Vector2(112, 84)
	_splash.add_child(logo)
	var words := SkyLook.label("Good to see you, %s." % String(profile.get("name", "Guest")).get_slice(" ", 0), 28,
			SkyLook.DIM, SkyLook.PLAIN)
	words.position = Vector2(0, size.y / 2.0 + 62)
	words.size.x = size.x
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_splash.add_child(words)
	var track := ColorRect.new()
	track.color = SkyLook.RAISED
	track.position = Vector2(size.x / 2.0 - 130, size.y / 2.0 + 30)
	track.size = Vector2(260, 4)
	_splash.add_child(track)
	var done := ColorRect.new()
	done.color = SkyLook.AMBER
	done.size = Vector2(0, 4)
	track.add_child(done)
	sound("skyos_start", -7.0)
	var going := _splash.create_tween()
	going.tween_property(done, "size:x", 260.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	going.tween_property(_splash, "modulate:a", 0.0, 0.25)
	going.tween_callback(_end_start_up)


func _end_start_up() -> void:
	if _splash != null:
		_splash.queue_free()
		_splash = null


## Sets the clock.
func tick() -> void:
	_time.text = clock_text()
	_day.text = day_text()


func _process(_delta: float) -> void:
	var minute := int(Time.get_unix_time_from_system() / 60.0)
	if minute != _minute:
		_minute = minute
		tick()


func _input(event: InputEvent) -> void:
	if not in_use:
		return
	if event is InputEventMouseButton and event.pressed:
		var at := (event as InputEventMouseButton).position
		if _splash != null:
			_end_start_up()
			get_viewport().set_input_as_handled()
			return
		if _menu.visible and not _menu.get_rect().has_point(at) and not _start.get_global_rect().has_point(at):
			_menu.hide()
		if at.y < _desk.size.y and not (_menu.visible and _menu.get_rect().has_point(at)):
			for i: int in range(_desk.get_child_count() - 1, -1, -1):
				var window := _desk.get_child(i) as SkyWindow
				if window.visible and window.get_rect().has_point(at):
					if window != active:
						_bring_forward(window)
					break
	elif event is InputEventKey and event.pressed and event.ctrl_pressed:
		match (event as InputEventKey).keycode:
			KEY_TAB:
				_bring_forward(_desk.get_child(0) as SkyWindow if _desk.get_child_count() > 0 else null)
				get_viewport().set_input_as_handled()
			KEY_W:
				if active != null:
					close(active.program.id)
				get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		_end_start_up()


func _bring_forward(window: SkyWindow) -> void:
	if window == null:
		return
	if not window.visible:
		window.show()
		if in_use:
			window.program._wake()
	if active != null and active != window:
		active.active = false
	active = window
	window.active = true
	_desk.move_child(window, -1)
	memory("desk")["last"] = window.program.id
	get_viewport().gui_release_focus()
	if in_use:
		window.program._take_keys()
	_show_tabs()


func _hide_window(window: SkyWindow) -> void:
	window.hide()
	window.active = false
	if in_use:
		window.program._rest()
	if active == window:
		active = null
	_bring_next()


func _bring_next() -> void:
	for i: int in range(_desk.get_child_count() - 1, -1, -1):
		var window := _desk.get_child(i) as SkyWindow
		if window.visible:
			_bring_forward(window)
			return
	get_viewport().gui_release_focus()
	_show_tabs()


func _make_icons() -> void:
	var all := programs()
	var place := 0
	for id: String in all:
		var button := Button.new()
		button.name = id.to_pascal_case()
		button.size = ICON_CELL - Vector2(8, 6)
		button.position = Vector2(14 + (place / 6) * ICON_CELL.x, 14 + (place % 6) * ICON_CELL.y)
		button.add_theme_stylebox_override("normal", SkyLook.box(Color(0, 0, 0, 0), 8))
		button.add_theme_stylebox_override("hover", SkyLook.box(Color(SkyLook.HOVER, 0.55), 8))
		button.add_theme_stylebox_override("pressed", SkyLook.box(Color(SkyLook.AMBER, 0.35), 8))
		button.pressed.connect(open.bind(id))
		button.draw.connect(func() -> void:
			SkyLook.draw_icon(button, all[id].icon, Vector2(button.size.x / 2.0 - 24, 8), 48)
			var wide := SkyLook.text_width(all[id].title, 21)
			var at := Vector2((button.size.x - wide) / 2.0, 62)
			SkyLook.write(button, all[id].title, at + Vector2(1, 2), wide + 4, 21, Color(0, 0, 0, 0.7))
			SkyLook.write(button, all[id].title, at, wide + 4, 21, SkyLook.INK))
		add_child(button)
		place += 1


func _make_taskbar() -> void:
	var back := SkyLook.box(Color(SkyLook.NIGHT, 0.94), 0, 8, 6)
	back.border_color = SkyLook.LINE
	back.border_width_top = 1
	_bar.add_theme_stylebox_override("panel", back)
	add_child(_bar)
	_bar.position = Vector2(0, size.y - TASKBAR)
	_bar.size = Vector2(size.x, TASKBAR)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_bar.add_child(row)
	_start = SkyLook.button("", func() -> void: _menu.visible = not _menu.visible)
	_start.name = "Start"
	_start.custom_minimum_size = Vector2(52, 36)
	_start.draw.connect(func() -> void: paint_mark(_start, _start.size / 2.0 - Vector2(10, 12), 24))
	row.add_child(_start)
	_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tabs.add_theme_constant_override("separation", 6)
	row.add_child(_tabs)
	_day = SkyLook.label("", 20, SkyLook.DIM, SkyLook.PLAIN)
	row.add_child(_day)
	_time = SkyLook.label("", 24)
	_time.name = "Clock"
	row.add_child(_time)


func _show_tabs() -> void:
	for old: Node in _tabs.get_children():
		_tabs.remove_child(old)
		old.queue_free()
	for id: String in windows:
		var window := windows[id]
		var tab := SkyLook.button("      " + window.title, _on_tab.bind(window))
		tab.name = id.to_pascal_case()
		if window == active:
			var lit := SkyLook.box(SkyLook.HOVER, 6, 14, 4)
			lit.border_color = SkyLook.AMBER
			lit.border_width_bottom = 3
			tab.add_theme_stylebox_override("normal", lit)
		tab.draw.connect(func() -> void: SkyLook.draw_icon(tab, window.icon, Vector2(10, tab.size.y / 2.0 - 11), 22))
		_tabs.add_child(tab)


func _on_tab(window: SkyWindow) -> void:
	if window == active:
		_hide_window(window)
	else:
		_bring_forward(window)


func _make_menu() -> void:
	_menu = PanelContainer.new()
	_menu.add_theme_stylebox_override("panel", SkyLook.box(SkyLook.PANEL, 8, 14, 14, SkyLook.LINE))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	column.custom_minimum_size.x = 270
	_menu.add_child(column)
	column.add_child(SkyLook.label(profile.get("name", "Guest"), 28))
	column.add_child(SkyLook.label(profile.get("job", "Visitor"), 20, SkyLook.AMBER, SkyLook.PLAIN))
	var all := programs()
	for id: String in all:
		var entry := _menu_button(all[id].title, open.bind(id))
		entry.draw.connect(func() -> void: SkyLook.draw_icon(entry, all[id].icon, Vector2(8, 7), 22))
		column.add_child(entry)
	column.add_child(HSeparator.new())
	var off := _menu_button("Switch off", func() -> void: switched_off.emit())
	off.name = "SwitchOff"
	column.add_child(off)
	column.add_child(SkyLook.label("Ctrl+Tab  next window     Ctrl+W  close", 17, SkyLook.DIM, SkyLook.PLAIN))
	add_child(_menu)
	_menu.reset_size()
	_menu.position = Vector2(8, size.y - TASKBAR - _menu.get_combined_minimum_size().y - 8)
	_menu.hide()


func _menu_button(text: String, action: Callable) -> Button:
	var made := SkyLook.button(text, action)
	made.alignment = HORIZONTAL_ALIGNMENT_LEFT
	made.add_theme_stylebox_override("normal", SkyLook.box(Color(0, 0, 0, 0), 5, 40, 3))
	made.add_theme_stylebox_override("hover", SkyLook.box(SkyLook.HOVER, 5, 40, 3))
	return made
