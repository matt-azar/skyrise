class_name TvSwitcher
extends TvDeskPanel
## The vision switcher. The top row puts a picture on air, the row below lines
## one up, and CUT, AUTO or the lever trades them. It also counts the station
## onto the air, and runs a show with the director calling.
##
## The origin is on the desk top, facing the operator.

const SOURCES: Array[StringName] = [
	&"cam1", &"cam2", &"cam3", &"cam4", &"cam5", &"cam6", &"vtr", &"dish", &"slate", &"weather", &"card",
]
const PRINTS: Array[String] = ["1", "2", "3", "4", "5", "6", "VTR", "DISH", "SLATE", "MAP", "CARD"]
const TITLES: Array[String] = [
	"Camera 1", "Camera 2", "Camera 3", "Camera 4", "Camera 5", "Camera 6", "Tape", "Satellite dish", "Slate", "Weather map", "Test card",
]
const STYLES: Array[String] = ["Dissolve", "Wipe", "Iris"]
const RATES: Array[float] = [0.5, 1.0, 2.0, 4.0]
const STRAPS: Array[Array] = [
	["Good evening", "Vesper Television, Channel 45"], ["Live from Studio A", "Vesper Television"],
	["Dolores Pym", "Clock collector"], ["Ray Obermeyer", "City councilman"],
	["Marguerite Vane", "Weather"], ["Lt. Sam Okafor", "Harbor Patrol"],
	["Dr. Edmund Lisle", "Marine biologist"], ["Mrs. A. Pell", "Tenth Avenue resident"], ["Buster", "Lost dog, found Tuesday"],
	["Eyewitness", "West 43rd Street"], ["Hector Ruiz", "Bakery owner"], ["Listener", "By telephone"],
	["Technical difficulties", "Please stand by"], ["Sports", "Harbor City 4, Visitors 0"], ["Good night", "Vesper Television"],
]
const COUNT_WORDS := 4.2 # Seconds into the countdown when the numbers start.
const COUNT_LENGTH := 9.6
const COVER_OPEN := -112.0

var net: TvNet
var style := 0
var rate := 1
var strap := 0
## Seconds into the countdown, or below 0 when there is none.
var counting := -1.0
var cover_open := false
var show_caller: TvShow

var _voice: Voice
var _cover: Node3D
var _lever: Node3D
var _lever_up := false # Which end the lever rests at.
var _by_hand := false
var _was_mixing := 0.0
var _readout: Label3D
var _readout_line: Label3D
var _live_lamp: MeshInstance3D
var _said_numbers := false
var _near := false
var _far_view: Transform3D
var _counting_for_show := false


func _ready() -> void:
	remember()
	net = TvNet.of(self)
	lay_face(Vector3(0, 0.105, 0), 18.0)
	_lay_out()
	_tilt(0.0)
	open_desk("Work the vision switcher", "[1]-[0]  Line up     [Space]  Cut     [Enter]  Auto     [V]  Closer     [Esc]  Step back",
			Vector3(1.3, 0.3, 0.5), Vector3(0, 0.12, 0.02), Vector3(0, 0.86, 1.02), Vector3(0, 0.61, -0.2))
	desk.name = "Switcher"
	desk.field_of_view = 74.0
	_far_view = desk.view.transform
	desk.finished.connect(func() -> void: _look_closer(false))
	_voice = Voice.add_to(self, Vector3(0.5, 0.3, -0.2), -2.0)
	show_caller = TvShow.new()
	show_caller.name = "Show"
	show_caller.net = net
	show_caller.changed.connect(refresh)
	add_child(show_caller)
	net.program_changed.connect(_on_program_changed)
	net.preview_changed.connect(refresh)
	net.on_air_changed.connect(_on_air_changed)
	net.caption_changed.connect(refresh)
	FloorManager.when_complete(refresh)


func capture() -> Variant:
	return {"style": style, "rate": rate, "strap": strap}


func restore(state: Variant) -> void:
	style = clampi(int(state.style), 0, STYLES.size() - 1)
	rate = clampi(int(state.rate), 0, RATES.size() - 1)
	strap = clampi(int(state.strap), 0, STRAPS.size() - 1)
	refresh()


func _lay_out() -> void:
	engrave("PROGRAM", Vector2(-0.565, 0.128), 0.014, Color("#ff9a80"))
	engrave("PREVIEW", Vector2(-0.567, 0.036), 0.014, Color("#90e8a8"))
	for i: int in SOURCES.size():
		var x := -0.585 + i * 0.057
		var small := 0.011 if PRINTS[i].length() > 3 else 0.014 if PRINTS[i].length() > 1 else 0.026
		add_key(StringName("pgm_%d" % i), Vector2(x, 0.092), Vector2(0.05, 0.05), PRINTS[i], TITLES[i] + " on air now", small)
		add_key(StringName("pvw_%d" % i), Vector2(x, 0.0), Vector2(0.05, 0.05), PRINTS[i], "Line up " + TITLES[i].to_lower(), small)
	# The name straps.
	engrave("NAME STRAP", Vector2(-0.555, -0.052), 0.013)
	box(Vector3(0.31, 0.062, 0.006), Vector3(-0.4, -0.096, 0.001), "#0a0806 r0.15", face)
	_readout = words("", 0.02, Vector3(-0.545, -0.086, 0.0048), Color("#ffb648"), "terminal", face)
	_readout_line = words("", 0.015, Vector3(-0.545, -0.11, 0.0048), Color("#c87820"), "terminal", face)
	for label: Label3D in [_readout, _readout_line]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.visibility_range_end = 5.0
	add_key(&"strap_back", Vector2(-0.213, -0.096), Vector2(0.036, 0.05), "<", "Last name", 0.024)
	add_key(&"strap_next", Vector2(-0.171, -0.096), Vector2(0.036, 0.05), ">", "Next name", 0.024)
	add_key(&"strap", Vector2(-0.11, -0.096), Vector2(0.07, 0.05), "STRAP", "Name strap on or off", 0.014)
	add_key(&"key", Vector2(-0.025, -0.096), Vector2(0.08, 0.05), "KEY CAM 3", "Weather map behind camera 3", 0.0125)
	# How one picture becomes the next.
	engrave("TRANSITION", Vector2(0.137, 0.128), 0.013)
	for i: int in STYLES.size():
		add_key(StringName("style_%d" % i), Vector2(0.093 + i * 0.0, 0.092 - i * 0.046), Vector2(0.075, 0.038), STYLES[i].to_upper(), STYLES[i], 0.0115)
	add_key(&"rate", Vector2(0.18, 0.092), Vector2(0.075, 0.038), "1 SEC", "How long a transition takes", 0.0125)
	add_key(&"cut", Vector2(0.093, -0.096), Vector2(0.075, 0.062), "CUT", "Cut", 0.022)
	add_key(&"auto", Vector2(0.18, -0.096), Vector2(0.075, 0.062), "AUTO", "Mix by itself", 0.02)
	# The lever.
	box(Vector3(0.11, 0.25, 0.002), Vector3(0.302, 0.0, 0.001), "#0a0a0c r0.6", face)
	for i: int in 9:
		box(Vector3(0.014, 0.0018, 0.001), Vector3(0.258, -0.096 + i * 0.024, 0.0025), "#d9cfb8 r0.5", face)
	_lever = pivot(Vector3(0.302, 0, -0.06), face)
	box(Vector3(0.012, 0.012, 0.15), Vector3(0, 0, 0.09), "chrome", _lever)
	var grip := cylinder(0.014, 0.075, Vector3(0, 0, 0.168), "#c9652a r0.35", _lever)
	grip.rotation.z = PI / 2.0
	var lever_key := PanelKey.new()
	lever_key.title = "Drag to mix by hand"
	lever_key.travel = 0.2
	lever_key.area = Rect2(0.25, -0.125, 0.104, 0.25)
	lever_key.cap = grip
	keys[&"lever"] = lever_key
	# Going live.
	box(Vector3(0.23, 0.27, 0.002), Vector3(0.497, 0.0, 0.001), "#7a2016 r0.5", face)
	engrave("TRANSMISSION", Vector2(0.497, 0.118), 0.014)
	add_key(&"live", Vector2(0.497, 0.055), Vector2(0.1, 0.068), "GO LIVE", "Go live", 0.02)
	_cover = pivot(Vector3(0.497, 0.096, 0.012), face)
	var glass := "#e84a30 r0.1 a0.42"
	box(Vector3(0.122, 0.09, 0.003), Vector3(0, -0.045, 0.032), glass, _cover)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.003, 0.09, 0.03), Vector3(side * 0.0595, -0.045, 0.017), glass, _cover)
	box(Vector3(0.122, 0.003, 0.03), Vector3(0, -0.0885, 0.017), glass, _cover)
	cylinder(0.005, 0.13, Vector3(0, 0, 0.004), "chrome", _cover).rotation.z = PI / 2.0
	add_key(&"show", Vector2(0.497, -0.066), Vector2(0.16, 0.05), "RUN THE SHOW", "Run the show with the director", 0.0155)
	_live_lamp = ball(0.011, Vector3(0.6, 0.055, 0.004), PAINTS[&"dark"], face)


func refresh() -> void:
	for i: int in SOURCES.size():
		var up := net.program == SOURCES[i]
		light(StringName("pgm_%d" % i), &"red" if up else &"off")
		light(StringName("pvw_%d" % i), &"green" if net.preview == SOURCES[i] else &"off")
	for i: int in STYLES.size():
		light(StringName("style_%d" % i), &"amber" if style == i else &"off")
	keys[&"rate"].words.text = "%s SEC" % str(RATES[rate]).trim_suffix(".0")
	light(&"cut", &"white")
	light(&"auto", &"amber" if net.mixing > 0.0 else &"white")
	light(&"strap", &"amber" if not net.caption.is_empty() else &"off")
	light(&"key", &"green" if is_keyed() else &"off")
	light(&"show", &"amber" if show_caller.running else &"teal")
	light(&"live", &"red" if net.on_air else &"off")
	_live_lamp.material_override = Blocks.material(PAINTS[&"red" if net.on_air else &"dark"])
	_readout.text = STRAPS[strap][0]
	_readout_line.text = STRAPS[strap][1]


func is_keyed() -> bool:
	return net.key_of(&"cam3") == &"weather"


func line_up(id: StringName) -> void:
	if net.mixing <= 0.0:
		net.choose_preview(id)


func auto() -> void:
	net.take(RATES[rate], style)
	refresh()


## Counts the station onto the air. Doing it again calls it off.
func count_in(for_show := false) -> void:
	if counting >= 0.0:
		counting = -1.0
		_voice.speak("tv_control/hold")
		show_caller.stop()
	elif net.on_air:
		if for_show:
			show_caller.start()
		else:
			show_caller.stop()
			net.go_live(false)
			_voice.speak("tv_control/clear")
	else:
		counting = 0.0
		_said_numbers = false
		_counting_for_show = for_show
		_voice.speak("tv_control/ten_seconds")
	refresh()


func lift_cover(now: bool) -> void:
	if now != cover_open:
		cover_open = now
		Sounds.play(self, "switch", face.position, -10.0, 1.3 if now else 1.1)
		create_tween().tween_property(_cover, "rotation:x", deg_to_rad(COVER_OPEN if now else 0.0), 0.18)


func _key_pressed(id: StringName) -> void:
	var number := String(id).get_slice("_", 1)
	if String(id).begins_with("pgm_"):
		net.cut(SOURCES[int(number)])
	elif String(id).begins_with("pvw_"):
		line_up(SOURCES[int(number)])
	elif String(id).begins_with("style_"):
		style = int(number)
	match id:
		&"cut":
			net.cut()
		&"auto":
			auto()
		&"rate":
			rate = (rate + 1) % RATES.size()
		&"strap_back", &"strap_next":
			strap = posmod(strap + (1 if id == &"strap_next" else -1), STRAPS.size())
			if not net.caption.is_empty():
				net.set_caption(STRAPS[strap][0], STRAPS[strap][1])
		&"strap":
			if net.caption.is_empty():
				net.set_caption(STRAPS[strap][0], STRAPS[strap][1])
			else:
				net.set_caption("")
		&"key":
			net.set_key(&"cam3", &"" if is_keyed() else &"weather")
		&"live":
			if cover_open:
				Sounds.play(self, "breaker", face.position, -6.0)
				count_in()
			else:
				lift_cover(true)
		&"show":
			if show_caller.running:
				show_caller.stop()
				net.go_live(false)
				_voice.speak("tv_control/clear")
			else:
				count_in(true)
	refresh()


func _fader_moved(id: StringName, value: float) -> void:
	if id != &"lever":
		return
	_by_hand = true
	var amount := 1.0 - value if _lever_up else value
	_tilt(value)
	net.mix_by_hand(amount, style)
	if amount >= 1.0:
		_let_go()
	if not is_zero_approx(net.mixing):
		light(&"auto", &"amber")


func _let_go() -> void:
	super()
	_by_hand = false


func _shortcut(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return false
	var code := key.physical_keycode
	var number := KEY_9 - code
	if code >= KEY_0 and code <= KEY_9:
		number = 9 if code == KEY_0 else code - KEY_1
		press(StringName(("pgm_%d" if key.shift_pressed else "pvw_%d") % number))
		return true
	match code:
		KEY_MINUS:
			press(&"pgm_10" if key.shift_pressed else &"pvw_10")
		KEY_SPACE:
			press(&"cut")
		KEY_ENTER, KEY_KP_ENTER:
			press(&"auto")
		KEY_V:
			_look_closer(not _near)
		_:
			return false
	return true


## A picture on the wall can be clicked to line it up.
func _clicked_elsewhere(at: Vector2) -> void:
	var camera := get_viewport().get_camera_3d()
	for screen: TvScreen in get_tree().get_nodes_in_group(TvVideoWall.TUBES):
		var plane := Plane(screen.global_basis.z.normalized(), screen.global_position)
		var hit: Variant = plane.intersects_ray(camera.project_ray_origin(at), camera.project_ray_normal(at))
		if hit != null and screen.source in SOURCES:
			var local := screen.to_local(hit)
			if absf(local.x) < screen.size.x / 2.0 and absf(local.y) < screen.size.y / 2.0:
				press(StringName("pvw_%d" % SOURCES.find(screen.source)))


func _look_closer(now: bool) -> void:
	_near = now
	desk.view.transform = _far_view if not now else Transform3D(
			Basis.looking_at(Vector3(0, -0.575, -0.32)), Vector3(0, 0.68, 0.32))
	desk.field_of_view = 62.0 if now else 74.0


func _process(delta: float) -> void:
	if not _by_hand:
		if net.mixing > 0.0:
			_tilt(1.0 - net.mixing if _lever_up else net.mixing)
		elif _was_mixing > 0.0:
			_tilt(1.0 if _lever_up else 0.0)
	_was_mixing = net.mixing
	if counting < 0.0:
		return
	counting += delta
	light(&"live", &"amber" if fmod(counting, 0.6) < 0.3 else &"off")
	if counting > COUNT_WORDS and not _said_numbers:
		_said_numbers = true
		_voice.speak("tv_control/count")
	if counting > COUNT_LENGTH:
		counting = -1.0
		net.go_live(true)
		if _counting_for_show:
			show_caller.start()
		refresh()


func _tilt(value: float) -> void:
	keys[&"lever"].value = value
	_lever.rotation.x = lerpf(0.62, -0.62, value)


func _on_program_changed() -> void:
	# A finished mix leaves the lever at its other end.
	if _was_mixing > 0.0 or net.mixing > 0.0 or _by_hand:
		_lever_up = keys[&"lever"].value > 0.5
		_tilt(1.0 if _lever_up else 0.0)
	_was_mixing = 0.0
	refresh()


func _on_air_changed(live: bool) -> void:
	if live:
		sound("tv_theme", Vector3(0, 0.6, -1.2), 0.0)
	counting = -1.0
	refresh()
