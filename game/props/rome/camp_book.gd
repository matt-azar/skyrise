class_name RomeCampBook
extends Prop
## "Is not the leaf turn'd down where I left reading?" The player finds the leaf and reads
## on by the taper. The taper burns ill. When they look up from the page, somebody is
## there, under a mantle, with no face. When they stand, nobody is.
##
## The figure never moves while it is looked at. It is nearer each time the page has been.

const TEXT := "rome_camp/book"
const PAGE := Vector2(0.17, 0.235)
const LEAF := 3 # The spread with its corner turned down, counted from 0.
const READING := "[A] [D]  Turn the leaves      [W]  Look up      [Esc]  Stand up"
const LOOKING := "[S]  Look down at the page      [Esc]  Stand up"
const BED := Transform3D(Basis(Vector3.RIGHT, -0.36), Vector3(0, 0.8, 0.0)) # Where the book lies.
const EYE := Vector3(0, 1.24, -0.6)
const CLOSE := Vector3(0, 1.1, -0.115) # Bent over the page.
const FLAME := Vector3(-0.29, 0.945, 0.08)
## Where it stands, each time nearer. From here, toward the door of the tent.
const PLACES: Array[Vector3] = [Vector3(-0.62, 0, 5.15), Vector3(-0.35, 0, 3.3), Vector3(-0.12, 0, 1.75)]

## The spread that lies open.
var spread := 0
var found := false
var seen := 0
## The camera is on the tent, not on the page.
var is_up := false
## How far the talk with it has come, and -1 when it is over.
var said := 0
var place := -1

var _station: PropStation
var _sheets: Array[SubViewport] = [] # Left, right, and the two sides of a turning leaf.
var _pages: Array[MeshInstance3D] = []
var _leaf: Node3D
var _corner: MeshInstance3D
var _ghost: Node3D
var _taper: MeshInstance3D
var _light: OmniLight3D
var _voice: Voice
var _its: Voice
var _boy: Voice
var _cover: CanvasLayer
var _shade: ShaderMaterial
var _data: Dictionary
var _run := 0
var _gaze := 0.0
var _burn := 1.0
var _looked := 0.0
var _read_on := 0.0
var _turning := false
var _busy := false
var _eager := false # Space came while Brutus was still finding his words.
var _hush := 0.0
var _hushed := false
var _loud := 0.0


func _ready() -> void:
	_data = Document.find(TEXT)
	var stand := pivot(Vector3.ZERO)
	stand.transform = BED
	rounded(Vector3(0.42, 0.012, 0.28), 0.005, Vector3(0, -0.028, 0), RomeCampKit.DARKWOOD, stand)
	box(Vector3(0.4, 0.02, 0.012), Vector3(0, -0.014, -0.136), RomeCampKit.DARKWOOD, stand)
	rounded(Vector3(0.37, 0.006, 0.25), 0.003, Vector3(0, -0.018, 0), "#3a1512 r0.7", stand)
	for side: float in [-1.0, 1.0]: # The rest of the leaves
		box(Vector3(PAGE.x - 0.002, 0.012, PAGE.y - 0.002), Vector3(side * PAGE.x / 2.0, -0.009, 0), "#b7a47c r1", stand)
	for i: int in 4:
		var sheet := SubViewport.new()
		sheet.size = DocumentPage.pixels(_data)
		sheet.disable_3d = true
		add_child(sheet)
		_sheets.append(sheet)
	_leaf = pivot(Vector3(0, -0.001, 0), stand)
	# Whoever sits at the book looks along +Z, so the left page is at +X.
	_pages = [_page(0, Vector3(PAGE.x / 2.0, -0.002, 0), false, stand), _page(1, Vector3(-PAGE.x / 2.0, -0.002, 0), false, stand),
			_page(2, Vector3(-PAGE.x / 2.0, 0.0005, 0), false, _leaf), _page(3, Vector3(-PAGE.x / 2.0, -0.0005, 0), true, _leaf)]
	_leaf.visible = false
	_corner = part(Shapes.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.034, 0), Vector2(0, 0.034)]), 0.001, Blocks.material("#8f7d58 r1")), Vector3.ZERO, stand)
	_corner.transform = Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)), Vector3(-PAGE.x + 0.0, 0.0012, PAGE.y / 2.0 - 0.034))
	# The taper
	lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.046, 0.01), Vector2(0.012, 0.018), Vector2(0.012, 0.05), Vector2(0.018, 0.058), Vector2(0, 0.055)], Vector3(FLAME.x, 0.72, FLAME.z), RomeCampKit.BRONZE)
	cylinder(0.009, 0.16, Vector3(FLAME.x, 0.853, FLAME.z), "#d8caa2 r0.6")
	_taper = RomeFlame.add(self, FLAME, 0.075)
	_light = lamp(FLAME + Vector3(0, 0.12, 0), Color("ffb066"), 0.7, 3.4)
	_voice = Voice.add_to(self, EYE + Vector3(0, -0.1, 0.1))
	_its = Voice.add_to(self, Vector3(0, 1.5, 2))
	_its.earshot = 20.0
	_boy = Voice.add_to(self, Vector3(1.9, 0.7, 0.4))
	_make_ghost()
	_station = station("Sit and read", READING, Vector3(0.62, 0.34, 0.42), Vector3(0.02, 0.86, 0.04), CLOSE, BED.origin)
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_begin)
	_station.finished.connect(_stand_up)
	_cover = CanvasLayer.new()
	_cover.layer = 0 # Over the room, and under the words.
	_cover.visible = false
	add_child(_cover)
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade = ShaderMaterial.new()
	_shade.shader = load("res://game/props/rome/camp_dark.gdshader") as Shader
	shade.material = _shade
	_cover.add_child(shade)
	set_process(false)
	remember()
	_open_at(spread)


func _page(sheet: int, at: Vector3, back: bool, parent: Node3D) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = PAGE
	var material := StandardMaterial3D.new()
	material.roughness = 0.85
	material.albedo_texture = _sheets[sheet].get_texture()
	material.emission_enabled = true
	material.emission_texture = _sheets[sheet].get_texture()
	material.emission_energy_multiplier = 0.1
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mesh.material = material
	var node := part(mesh, at, parent)
	# Face up, with the top away from the reader. The back of a leaf faces down until it is turned.
	node.basis = Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)) if not back else Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))
	return node


func _make_ghost() -> void:
	_ghost = pivot(PLACES[0])
	RomeCampKit.cloth(_ghost, "ghost").rotation.y = PI
	# A little light of its own, from nowhere.
	lamp(Vector3(0.5, 2.1, -1.1), Color("b9c6e8"), 0.5, 2.4, _ghost)
	_ghost.visible = false


func spreads() -> int:
	return (_data.pages as Array).size() / 2


func _draw(sheet: int, number: int) -> void:
	for old: Node in _sheets[sheet].get_children():
		old.queue_free()
	_sheets[sheet].add_child(DocumentPage.new(_data, clampi(number, 0, (_data.pages as Array).size() - 1)))
	_sheets[sheet].render_target_update_mode = SubViewport.UPDATE_ONCE


func _open_at(number: int) -> void:
	spread = number
	_draw(0, number * 2)
	_draw(1, number * 2 + 1)
	_corner.visible = spread <= LEAF
	_corner.position.y = 0.0014 if spread == LEAF else -0.0045
	_corner.position.x = -PAGE.x + (0.0 if spread == LEAF else -0.006)


func turn(step: int) -> void:
	var next := spread + step
	if _turning or is_up or next < 0 or next >= spreads():
		return
	_turning = true
	var forward := step > 0
	# The leaf in the air has the page it leaves on one side and the page it brings on the other.
	_draw(2, spread * 2 + 1 if forward else next * 2 + 1)
	_draw(3, next * 2 if forward else spread * 2)
	_leaf.rotation.z = 0.0 if forward else -PI
	await get_tree().process_frame
	await get_tree().process_frame
	_leaf.visible = true
	_corner.visible = false
	if forward:
		_draw(1, next * 2 + 1)
	else:
		_draw(0, next * 2)
	sound("page", BED.origin, -8.0, randf_range(0.92, 1.05))
	var over := create_tween().set_trans(Tween.TRANS_SINE)
	over.tween_property(_leaf, ^"rotation:z", -PI if forward else 0.0, 0.42)
	await over.finished
	_open_at(next)
	await get_tree().process_frame
	await get_tree().process_frame
	_leaf.visible = false
	_turning = false
	_read_on = 0.0
	if spread == LEAF and not found:
		found = true
		_voice.speak("rome_camp/here")
		_station.say_hint(READING.replace("Turn the leaves", "Read on"))


func _begin() -> void:
	_run += 1
	said = 0
	place = -1
	is_up = false
	_gaze = 0.0
	_burn = 1.0
	_read_on = 0.0
	_looked = 0.0
	_busy = false
	_eager = false
	_cover.visible = true
	set_process(true)
	var rome := Rome.of(self)
	if rome != null:
		rome.tell(&"camp_book", {"from": "stand"})
	if not found:
		_voice.speak("rome_camp/leaf")


func _on_pressed(event: InputEvent) -> void:
	if event.is_echo():
		return
	var mouse := event as InputEventMouseMotion
	if event.is_action_pressed(&"forward") or event.is_action_pressed(&"look_up") or (mouse != null and mouse.screen_relative.y < -28.0):
		_look(true)
	elif event.is_action_pressed(&"back") or event.is_action_pressed(&"look_down") or (mouse != null and mouse.screen_relative.y > 28.0):
		_look(false)
	elif event.is_action_pressed(&"right"):
		turn(1)
	elif event.is_action_pressed(&"left"):
		turn(-1)
	elif RomeCampKit.fire(event):
		if is_up:
			_speak_to_it()
		else:
			turn(1)


func _look(up: bool) -> void:
	if is_up == up or _turning:
		return
	is_up = up
	_looked = 0.0
	if not up:
		_station.say_hint(READING)
	elif _ghost.visible:
		_station.say_hint(_ask())
	else:
		_station.say_hint(LOOKING)


## It can come once the leaf has been found and read past, and the page has been looked at long enough.
func is_near() -> bool:
	return spread > LEAF and _read_on > 2.4


func _process(delta: float) -> void:
	_gaze = move_toward(_gaze, 1.0 if is_up else 0.0, delta / 0.9)
	var way := smoothstep(0.0, 1.0, _gaze)
	var down := Transform3D(Basis.looking_at(BED.origin - CLOSE), CLOSE)
	var ahead := Transform3D(Basis.looking_at(Vector3(-0.35, 1.18, 4.0) - EYE), EYE + Vector3(0, 0.05, 0.02))
	_station.aim(global_transform * down.interpolate_with(ahead, way))
	if not is_up and spread > LEAF:
		var before := _read_on
		_read_on += delta
		if before < 2.4 and _read_on >= 2.4 and place < 0 and said == 0:
			_voice.speak("rome_camp/taper")
	# The page is being read, and nobody sees the rest of the tent.
	if _gaze == 0.0 and is_near() and said >= 0:
		var next := mini(place + 1, PLACES.size() - 1)
		if not _ghost.visible or (_looked > 1.2 and _ghost.has_meta(&"met")):
			place = next
			_ghost.position = PLACES[place]
			_ghost.look_at(global_transform * Vector3(EYE.x, 0, EYE.z), Vector3.UP, false)
			_ghost.visible = true
			_ghost.remove_meta(&"met")
	_looked += delta
	if is_up and _ghost.visible and _gaze > 0.6 and not _ghost.has_meta(&"met"):
		_ghost.set_meta(&"met", true)
		_meet()
	if said < 0 and is_up and _ghost.visible and _looked > 5.0:
		_gutter()
	_burning(delta)


func _burning(delta: float) -> void:
	var ill := is_near() or _ghost.visible
	var goal := 0.34 if ill else 1.0
	_burn = move_toward(_burn, goal, delta * (0.22 if goal < _burn else 0.7))
	var time := Time.get_ticks_msec() * 0.001
	var gutter := 1.0 + (1.0 - _burn) * 0.4 * (sin(time * 9.0) * sin(time * 23.0) - 0.2)
	_taper.scale = Vector3.ONE * _burn * gutter
	_light.light_energy = 0.7 * _burn * gutter
	_hush = move_toward(_hush, 1.0 if ill else 0.0, delta * 0.35)
	_quiet(_hush)
	var screen := get_viewport().get_visible_rect().size
	var camera := get_viewport().get_camera_3d()
	var shape := screen.x / maxf(screen.y, 1.0)
	var middle := Vector2(0.5, 0.52)
	if camera != null and _gaze > 0.5 and _ghost.visible:
		var at := _ghost.to_global(Vector3(0, 1.2, 0))
		if not camera.is_position_behind(at):
			middle = camera.unproject_position(at) / screen
	_shade.set_shader_parameter(&"shape", shape)
	_shade.set_shader_parameter(&"middle", middle)
	_shade.set_shader_parameter(&"near", lerpf(0.26, 0.1, _gaze))
	_shade.set_shader_parameter(&"far", lerpf(0.78, 0.62, _gaze))
	_shade.set_shader_parameter(&"dark", clampf((1.0 - _burn) * 1.45, 0.0, 0.96))


## The camp goes silent. Only the voices stay, so they leave the room's own bus.
func _quiet(amount: float) -> void:
	var bus := AudioServer.get_bus_index(Sounds.ROOM_BUS)
	if bus < 0:
		return
	if amount > 0.0 and not _hushed:
		_hushed = true
		_loud = AudioServer.get_bus_volume_db(bus)
	if _hushed:
		AudioServer.set_bus_volume_db(bus, _loud - 42.0 * amount)
		for voice: Voice in [_voice, _its]:
			if voice.is_speaking():
				voice.bus = &"Master"
		if amount <= 0.0:
			_hushed = false
			AudioServer.set_bus_volume_db(bus, _loud)


## The first moment it is seen, each time.
func _meet() -> void:
	var mine := _run
	var rome := Rome.of(self)
	if seen == 0 or said == 0:
		seen += 1
	if rome != null and not bool(rome.memory.get("ghost", false)):
		rome.memory["ghost"] = true
		rome.tell(&"ghost")
	_station.say_hint(_ask())
	if said != 0:
		return
	_busy = true
	await get_tree().create_timer(1.6, false).timeout
	if mine == _run and is_up:
		await _say(_voice, "who" if place == 0 else "comes")
	if mine == _run and is_up and place == 0:
		await _say(_voice, "eyes")
	if mine != _run:
		return
	_busy = false
	if _eager and is_up:
		_speak_to_it()


func _ask() -> String:
	var asks: Array[String] = ["Speak to it", "Ask why it comes", "Ask if you shall see it again", "Answer it"]
	return ("[Space]  %s      " % asks[said] if said >= 0 and said < asks.size() else "") + LOOKING


func _speak_to_it() -> void:
	if _busy or not _ghost.visible or said < 0:
		_eager = _busy and said == 0
		return
	_eager = false
	var mine := _run
	_busy = true
	var lines: Array = [["speak", "spirit"], ["why", "tell"], ["again", "at_philippi"], ["then"]][said]
	await _say(_voice, lines[0])
	if lines.size() > 1:
		await get_tree().create_timer(1.3, false).timeout
		if mine != _run:
			return
		_its.position = _ghost.position + Vector3(0, 1.5, 0)
		await _say(_its, lines[1])
	if mine != _run:
		return
	_busy = false
	said += 1
	if said == 4:
		said = -1
		_looked = 0.0
	if is_up:
		_station.say_hint(_ask())


func _say(voice: Voice, id: String) -> void:
	var mine := _run
	voice.speak("rome_camp/" + id)
	while mine == _run and voice.is_speaking():
		await get_tree().process_frame


## The flame goes down to nothing for a moment, and comes back to an empty tent.
func _gutter() -> void:
	_ghost.visible = false
	_ghost.remove_meta(&"met")
	_burn = 0.0
	_read_on = -1000.0
	place = -1
	sound("rome_snuff", FLAME, -8.0)
	_station.say_hint("[Esc]  Stand up")
	_voice.speak("rome_camp/vanished")


func _stand_up() -> void:
	_run += 1
	var was_there := _ghost.visible or said < 0
	_ghost.visible = false
	_ghost.remove_meta(&"met")
	place = -1
	is_up = false
	_cover.visible = false
	set_process(false)
	_taper.scale = Vector3.ONE
	_light.light_energy = 0.7
	_hush = 0.0
	_quiet(0.0)
	_station.hint = READING
	for voice: Voice in [_voice, _its]:
		if voice.is_speaking():
			voice.quiet()
	if was_there and seen > 0 and is_inside_tree():
		Rome.play(self, "4.3")
		_after()


## "The strings, my lord, are false."
func _after() -> void:
	var mine := _run
	await get_tree().create_timer(4.6, false).timeout
	var rome := Rome.of(self)
	if rome != null:
		rome.tell(&"strings_false")
	for one: Array in [["false", _boy], ["thinks", _voice], ["my_lord", _boy], ["nothing", _boy]]:
		if mine != _run:
			return
		await _say(one[1], one[0])
		await get_tree().create_timer(0.7, false).timeout


func _exit_tree() -> void:
	if _hushed:
		_quiet(0.0)


func capture() -> Dictionary:
	return {"spread": spread, "found": found, "seen": seen}


func restore(state: Dictionary) -> void:
	found = bool(state.get("found", false))
	seen = int(state.get("seen", 0))
	_open_at(clampi(int(state.get("spread", 0)), 0, spreads() - 1))
