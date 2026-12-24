class_name WaitingWindow
extends Prop
## One of the eight service windows: a shutter, a lamp, a tray, a grille to talk
## through and a stamp that falls by itself. The Bureau decides what it is for.

const OPENING := Vector3(1.5, 1.15, 1.04) # Width, height and sill.
const TRAY := Vector3(0, 1.052, 0.24)
const GRILLE := Vector3(0.66, 1.05, 0.3)
const NEAR := 3.6
const SHUTTER := "res://game/props/waiting/shutter.gdshader"

@export var number := 1

## How far the shutter is up, from 0 to 1, and where it is going.
var raised := 0.0
var _wanted := 0.0
var _shutter: MeshInstance3D
var _cover: OccluderInstance3D
var _look: ShaderMaterial
var _sign: MeshInstance3D
var _digit: Label3D
var _voice: Voice
var _lines: Array = []
var _then := Callable()
var _tray: Node3D
var _stamp: Node3D
var _service: Interactable
var _lever: Interactable
var _answers: Array = []
var _on_answer := Callable()
var _by_hand := false # A clerk's lever has the last word.
var _is_open_for_good := false
var _alone := 0.0
var _turn := 0
var _waiting_item: Held
var _typing: AudioStreamPlayer3D
var _busy := false
var _asking := false


func _ready() -> void:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(OPENING.x, OPENING.y)
	mesh.subdivide_depth = 0
	_look = ShaderMaterial.new()
	_look.shader = load(SHUTTER) as Shader
	_look.set_shader_parameter(&"tall", OPENING.y)
	mesh.material = _look
	_shutter = part(mesh, Vector3(0, OPENING.z + OPENING.y / 2.0, 0.085))
	_cover = OccluderInstance3D.new()
	var blind := QuadOccluder3D.new()
	blind.size = Vector2(OPENING.x, OPENING.y)
	_cover.occluder = blind
	_cover.position = Vector3(0, OPENING.z + OPENING.y / 2.0, 0.02)
	add_child(_cover)
	_sign = rounded(Vector3(0.36, 0.3, 0.12), 0.02, Vector3(0, 2.4, 0.2), "#e9dfc2 r0.4")
	_digit = words(str(number), 0.25, Vector3(0, 2.4, 0.262), Color("2a2520"), "bold")
	_make_counter()
	_voice = Voice.add_to(self, Vector3(GRILLE.x, 1.25, 0.2), -2.0)
	_voice.earshot = 8.0
	_voice.said.connect(func(_id: String) -> void: _next())
	_service = handle("", Vector3(1.4, 0.5, 0.42), Vector3(0, 1.3, 0.28), _on_used)
	handle("Press the button", Vector3(0.14, 0.24, 0.16), GRILLE + Vector3(0, 0.1, 0.06), func(_player: Player) -> void:
		sound("waiting_button", GRILLE, -10.0)
		if _voice.is_speaking():
			_skip()
		else:
			idle())
	_lever = handle("", Vector3(0.12, 0.34, 0.14), Vector3(-0.72, 1.32, -0.14), func(_player: Player) -> void:
		_by_hand = true
		_move(0.0 if _wanted > 0.5 else 1.0))
	box(Vector3(0.05, 0.3, 0.03), Vector3(-0.72, 1.3, -0.115), "#5b574f r0.45 m0.6")
	box(Vector3(0.02, 0.14, 0.05), Vector3(-0.72, 1.36, -0.14), "#b8452e r0.4")
	if number == 7:
		_typing = loop("loop_waiting_typing", Vector3(0, 1.0, -0.4), -13.0, 9.0)
		_typing.autoplay = true
	_set_raised(0.0)
	FloorManager.when_complete(_join)


func _make_counter() -> void:
	var grey := "#7c7f6c r0.45"
	var talk := [[Blocks.rounded_mesh(Vector3(0.13, 0.22, 0.07), 0.012, grey), WaitingKit.at(0, 0.11, 0)],
		[Blocks.box_mesh(Vector3(0.036, 0.036, 0.012), "#c9743a r0.4"), WaitingKit.at(0, 0.045, 0.037)]]
	for i: int in 6:
		talk.append([Blocks.box_mesh(Vector3(0.085, 0.005, 0.004), "#1c1916 r0.7"), WaitingKit.at(0, 0.1 + i * 0.017, 0.0355)])
	part(WaitingKit.join(talk), GRILLE)
	_tray = pivot(TRAY)
	part(WaitingKit.join([[Blocks.box_mesh(Vector3(0.36, 0.006, 0.24), "#a39d90 r0.3 m0.8"), WaitingKit.at(0, 0.0, 0)],
		[Blocks.box_mesh(Vector3(0.36, 0.03, 0.008), "#a39d90 r0.3 m0.8"), WaitingKit.at(0, 0.012, 0.12)],
		[Blocks.box_mesh(Vector3(0.12, 0.014, 0.012), "#5b574f r0.4 m0.6"), WaitingKit.at(0, 0.02, 0.128)]]), Vector3.ZERO, _tray)
	# On the clerk's desk, an arm that has done this many times.
	_stamp = pivot(Vector3(0.42, 0.755, -0.3))
	part(WaitingKit.join([[Blocks.box_mesh(Vector3(0.12, 0.02, 0.16), "#2a2520 r0.4"), WaitingKit.at(0, 0.01, 0)],
		[Blocks.cylinder_mesh(Vector3(0.016, 0.17, 0.016), "#a39d90 r0.3 m0.8"), WaitingKit.at(0, 0.1, -0.05)]]), Vector3.ZERO, _stamp)
	var head := pivot(Vector3(0, 0.15, 0), _stamp)
	head.name = "Head"
	part(WaitingKit.join([[Blocks.box_mesh(Vector3(0.06, 0.03, 0.06), "#b8452e r0.4"), WaitingKit.at(0, -0.03, 0.02)],
		[Blocks.cylinder_mesh(Vector3(0.02, 0.07, 0.02), "#2a2520 r0.3"), WaitingKit.at(0, 0.02, 0.02)],
		[Blocks.box_mesh(Vector3(0.02, 0.012, 0.08), "#a39d90 r0.3 m0.8"), WaitingKit.at(0, -0.01, -0.02)]]), Vector3.ZERO, head)


func _join() -> void:
	var bureau := WaitingBureau.of(self)
	if bureau == null:
		return
	bureau.windows[number] = self
	bureau.changed.connect(_show)
	_show()


func _show() -> void:
	var bureau := WaitingBureau.of(self)
	if bureau == null:
		return
	var open := bureau.active() == number or _is_open_for_good
	if not _by_hand:
		if open:
			_move(1.0)
		elif _alone <= 0.0 and not is_talking():
			_move(0.0)
	_light(open or _alone > 0.0)


func _light(on: bool) -> void:
	(_sign.mesh as ArrayMesh).surface_set_material(0, Blocks.material("#ffd98f r0.4 g1.5" if on else "#c9bf9f r0.4"))


func _process(delta: float) -> void:
	if not is_equal_approx(raised, _wanted):
		_set_raised(move_toward(raised, _wanted, delta / 1.6))
	if not _answers.is_empty(): # The answers go with whoever walks away, and come back.
		var near := WaitingKit.player(self).global_position.distance_to(global_position) < NEAR
		if near != _asking:
			_asking = near
			Captions.offer(self, _answers if near else [])
	if _alone > 0.0:
		_alone -= delta
		if _alone <= 0.0:
			_by_hand = false
			_show()
	var bureau := WaitingBureau.of(self)
	if bureau == null:
		return
	if _waiting_item != null:
		_service.prompt = "Take " + _waiting_item.title.to_lower() if not _waiting_item.title.begins_with("Your") else "Take y" + _waiting_item.title.substr(1)
	elif not _answers.is_empty():
		_service.prompt = "Answer"
	else:
		_service.prompt = "Let them finish" if is_talking() and bureau.active() == number else bureau.prompt_at(number)
	_lever.prompt = "Lower the shutter" if _wanted > 0.5 else "Raise the shutter"


func _set_raised(to: float) -> void:
	raised = to
	_look.set_shader_parameter(&"raised", raised)
	_shutter.visible = raised < 0.99
	_cover.visible = raised < 0.02


func _move(to: float) -> void:
	if is_equal_approx(to, _wanted):
		return
	_wanted = to
	sound("waiting_shutter", Vector3(0, 1.9, 0), -7.0, randf_range(0.94, 1.06))


## Somebody else's number: the shutter goes up a little, and nobody comes.
func expect_nobody() -> void:
	if _is_open_for_good or _by_hand or is_talking():
		return
	_alone = 8.0
	_light(true)
	_move(0.38)


func open_for_good() -> void:
	_is_open_for_good = true
	_by_hand = false
	stamp()
	_show()


func stamp() -> void:
	var head := _stamp.get_node(^"Head") as Node3D
	var fall := create_tween()
	fall.tween_property(head, "position:y", 0.19, 0.16).set_trans(Tween.TRANS_SINE)
	fall.tween_property(head, "position:y", 0.07, 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_callback(func() -> void: sound("waiting_stamp", Vector3(0.4, 0.8, -0.3), -2.0, randf_range(0.95, 1.05)))
	fall.tween_property(head, "position:y", 0.15, 0.3).set_delay(0.12)


# --- Talking


func is_talking() -> bool:
	return _voice.is_speaking() or not _lines.is_empty()


## Says lines from data/voices/waiting.json, then calls `then`.
func talk(lines: Array, then := Callable()) -> void:
	_lines = lines.duplicate()
	_then = then
	_answers = []
	if _voice.is_speaking():
		_voice.quiet()
	_next()


func _next() -> void:
	if _lines.is_empty():
		var then := _then
		_then = Callable()
		if then.is_valid():
			then.call()
		_show()
		return
	_voice.speak("waiting/" + String(_lines.pop_front()))


func _skip() -> void:
	_voice.quiet()
	_next()


## What the clerk says to somebody whose turn it isn't.
func idle() -> void:
	var bureau := WaitingBureau.of(self)
	if number == 7:
		_typing.stream_paused = true
		Captions.say(self, "(The typing stops. Somebody waits for you to go away.)")
		get_tree().create_timer(7.0, false).timeout.connect(func() -> void: _typing.stream_paused = false)
		return
	if float(number) in _out(bureau):
		Captions.say(self, "(Nobody. The board in the back says they're out.)")
		return
	var lines: Array = WaitingKit.data().clerks[number - 1].idle
	var line: String = lines[_turn % lines.size()]
	if number == 4 and bureau != null and bureau.step() == "held":
		line = "w4_idle_c"
	elif number == 3 and bureau != null:
		line = lines[1 if bureau.has_reached("photo") else 0]
	_turn += 1
	talk([line])


func _out(bureau: WaitingBureau) -> Array:
	var names: Array = []
	if bureau != null:
		for one: Variant in bureau.memory.get("out", []):
			names.append(float(one))
	return names


## Numbered answers for whoever stands here.
func offer(answers: Array, on_answer: Callable) -> void:
	_answers = answers
	_on_answer = on_answer
	_asking = false


func _exit_tree() -> void:
	if _asking and not _answers.is_empty():
		Captions.offer(self, [])


func _unhandled_input(event: InputEvent) -> void:
	if _answers.is_empty():
		return
	var picked := Captions.picked(event)
	if picked < 0 or picked >= _answers.size() or not _asking:
		return
	get_viewport().set_input_as_handled()
	choose(picked)


func choose(picked: int) -> void:
	_answers = []
	Captions.offer(self, [])
	_on_answer.call(picked)


func _on_used(player: Player) -> void:
	if _busy:
		return
	if _waiting_item != null:
		Hands.of(player).take(_lift_item())
		sound("page", TRAY, -10.0)
		return
	if not _answers.is_empty():
		return # They are on the screen, with their numbers.
	var bureau := WaitingBureau.of(self)
	if bureau == null:
		return
	if is_talking():
		_skip()
		return
	bureau.use_window(number, player)


# --- The tray


## Slides a folder out, if the player has none.
func offer_folder() -> void:
	var held := Hands.carried(self)
	if held == null or held.id != &"waiting_folder":
		_put_out(WaitingFolder.make(WaitingBureau.of(self)))


func offer_receipt() -> void:
	var bureau := WaitingBureau.of(self)
	var receipt := Held.new(&"waiting_receipt", "Receipt", Vector3(0.21, 0.004, 0.297))
	var sheet := WaitingPanel.make(WaitingSheet.of("receipt", bureau.memory.duplicate(true)), WaitingReader.PIXELS, Vector2(0.21, 0.297))
	sheet.rotation.x = -PI / 2.0
	sheet.position.y = 0.003
	receipt.add_child(sheet)
	receipt.verb = "Read"
	receipt.mass = 0.02
	receipt.pose = Transform3D(Basis.from_euler(Vector3(1.05, 0.1, 0)), Vector3(0.18, -0.25, -0.46))
	var kept := bureau.memory.duplicate(true)
	receipt.on_use = func(player: Player) -> void:
		WaitingReader.open(player, 0, func() -> int: return 1, func(_page: int) -> Control: return WaitingSheet.of("receipt", kept))
	_put_out(receipt)


func _put_out(item: Held) -> void:
	if _waiting_item != null:
		_lift_item().queue_free()
	_waiting_item = item
	item.position = Vector3(0, 0.006, 0)
	_tray.add_child(item)
	Blocks.light_from_probes(item)
	_slide(-0.3, 0.0)


func _lift_item() -> Held:
	var item := _waiting_item
	_waiting_item = null
	_tray.remove_child(item)
	return item


func _slide(from: float, to: float) -> void:
	_tray.position.z = TRAY.z + from
	sound("waiting_tray", TRAY, -8.0)
	create_tween().tween_property(_tray, "position:z", TRAY.z + to, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Takes the folder in, stamps it `times` times and gives it back.
func process(folder: Held, times: int, lines: Array) -> void:
	_busy = true
	var hands := folder.get_parent() as Hands
	if hands != null:
		hands.give()
	elif folder.get_parent() != null:
		folder.get_parent().remove_child(folder)
	_waiting_item = folder
	folder.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.006, 0))
	_tray.add_child(folder)
	_slide(0.0, -0.34)
	var work := create_tween()
	work.tween_interval(0.8)
	for i: int in times:
		work.tween_callback(stamp)
		work.tween_interval(0.75)
	work.tween_callback(func() -> void:
		_slide(-0.34, 0.0)
		talk(lines))
	work.tween_interval(0.6)
	work.tween_callback(func() -> void:
		_busy = false
		var player := WaitingKit.player(self)
		if _waiting_item == folder and player.global_position.distance_to(global_position) < NEAR and Hands.of(player).item == null:
			Hands.of(player).take(_lift_item()))


## The payment.
func swallow_nothing() -> void:
	_slide(0.0, -0.34)
	var work := create_tween()
	work.tween_interval(0.9)
	work.tween_callback(func() -> void: sound("waiting_till", Vector3(0, 0.9, -0.3), -8.0))
	work.tween_interval(0.7)
	work.tween_callback(_slide.bind(-0.34, 0.0))
