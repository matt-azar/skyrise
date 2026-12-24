class_name RomeCaesarDoor
extends Prop
## The front door of the house, and what the whole scene is about: whether to go out of it.
## It stands open. Going has the play's ending. Staying has a quiet one, which it doesn't.
##
## The origin is the middle of the doorway's threshold and +Z is into the house.

const WIDE := 1.08
const HIGH := 2.84

## "forth", "home", or nothing yet.
var went := ""

var _leaves: Array[Node3D] = []
var _bodies: Array[AnimatableBody3D] = []
var _bar: Node3D
var _go: Interactable
var _stay: Interactable
var _open_again: Interactable
var _shut := false
var _playing := false
var _voice: Voice
var _outside: OmniLight3D
var _pipe: AudioStreamPlayer3D
var _asked := false


func _ready() -> void:
	for side: float in [-1.0, 1.0]:
		var leaf := pivot(Vector3(side * WIDE, 0, 0.12))
		var body := AnimatableBody3D.new()
		body.sync_to_physics = false
		leaf.add_child(body)
		Blocks.add_shape(body, "Shape", Vector3(WIDE, HIGH, 0.07), Vector3(-side * WIDE / 2.0, HIGH / 2.0 + 0.02, 0))
		_planks(body, side)
		_leaves.append(leaf)
		_bodies.append(body)
	_bar = pivot(Vector3(2.4, 0.0, 0.2))
	rounded(Vector3(0.11, 2.05, 0.09), 0.015, Vector3(0, 1.03, 0), "rome_timber_moving", _bar)
	for y: float in [0.3, 1.75]:
		box(Vector3(0.118, 0.05, 0.098), Vector3(0, y, 0), "#34322f r0.6 m0.6", _bar)
	for side: float in [-1.0, 1.0]: # Where the bar rests.
		tube([Vector3(side * 1.18, 1.2, 0.06), Vector3(side * 1.18, 1.17, 0.3), Vector3(side * 1.18, 1.32, 0.32)] as Array[Vector3], 0.016, "#34322f r0.6 m0.6")
	_go = handle("Go forth to the Senate", Vector3(0.8, 0.9, 0.16), Vector3(-2.62, 1.35, 0.18), func(_player: Player) -> void: go_forth())
	_stay = handle("Bar the door and stay at home", Vector3(0.34, 2.0, 0.3), Vector3(2.4, 1.05, 0.24), func(_player: Player) -> void: stay())
	_open_again = handle("Unbar the door", Vector3(2.2, 1.2, 0.3), Vector3(0, 1.25, 0.24), func(_player: Player) -> void: _swing(false))
	_sign()
	_voice = Voice.add_to(self, Vector3(0, 1.7, 1.2))
	_voice.earshot = 22.0
	_outside = lamp(Vector3(0, 1.9, -1.4), Color("ffcf94"), 0.0, 6.5)
	_outside.visible = false
	_pipe = loop("loop_rome_caesar_pipe", Vector3(3.5, 1.4, 1.5), -9.0, 20.0)
	remember()
	_leaves_at(0.0)


## The Senate's summons, nailed up beside the door.
func _sign() -> void:
	rounded(Vector3(0.78, 0.86, 0.03), 0.008, Vector3(-2.62, 1.35, 0.12), "#a5613c r0.85")
	box(Vector3(0.66, 0.74, 0.004), Vector3(-2.62, 1.35, 0.1365), "#e9dfc6 r0.9")
	words("THE SENATE", 0.062, Vector3(-2.62, 1.62, 0.141), Color("5b2119"), "serif_bold")
	words("expects Caesar\nat eight o'clock", 0.056, Vector3(-2.62, 1.45, 0.141), Color("2a211b"), "serif")
	words("There is to be a crown.\nPlease don't mention it.", 0.038, Vector3(-2.62, 1.26, 0.141), Color("2a211b"), "serif")
	words("Decius", 0.075, Vector3(-2.5, 1.1, 0.141), Color("25356b"), "hand")


func _planks(to: Node3D, side: float) -> void:
	var middle := -side * WIDE / 2.0
	box(Vector3(WIDE - 0.02, HIGH, 0.045), Vector3(middle, HIGH / 2.0 + 0.02, 0), "rome_timber_moving", to)
	for y: float in [0.13, 0.98, 1.82, 2.74]:
		box(Vector3(WIDE - 0.04, 0.15, 0.07), Vector3(middle, y, 0), "#4a2e1c r0.7", to)
	for x: float in [0.07, 0.5, 0.93]:
		box(Vector3(0.11, HIGH - 0.06, 0.068), Vector3(-side * (x + 0.03), HIGH / 2.0 + 0.02, 0), "#4a2e1c r0.7", to)
	var studs := SurfaceTool.new()
	var stud := Shapes.sphere(Vector3(0.036, 0.036, 0.024), Blocks.material("#7a5a30 r0.42 m0.85"), 8)
	for y: float in [0.13, 0.98, 1.82, 2.74]:
		for x: float in [0.1, 0.32, 0.53, 0.75, 0.96]:
			for face: float in [-1.0, 1.0]:
				studs.append_from(stud, 0, Transform3D(Basis.IDENTITY, Vector3(-side * x, y, face * 0.037)))
	studs.set_material(Blocks.material("#7a5a30 r0.42 m0.85"))
	part(studs.commit(), Vector3.ZERO, to)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.055
	ring.outer_radius = 0.075
	ring.rings = 20
	ring.ring_segments = 8
	ring.material = Blocks.material("#7a5a30 r0.42 m0.85")
	for face: float in [-1.0, 1.0]:
		part(ring, Vector3(-side * 0.88, 1.38, face * 0.055), to).rotation.x = PI / 2.0


## 0 is wide open and 1 shut.
func _leaves_at(amount: float) -> void:
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		_leaves[i].rotation.y = side * deg_to_rad(lerpf(176.0, 0.0, amount))


func _swing(shut: bool) -> void:
	if _shut == shut:
		return
	_shut = shut
	_open_again.enabled = false
	if not shut:
		_pipe.stop()
		await _drop_bar(false)
	sound("rome_caesar_door", Vector3(0, 1.4, 0.2), -2.0, 1.0 if shut else 1.12)
	# Nobody is pushed by a leaf: it is only solid once it has stopped.
	for body: AnimatableBody3D in _bodies:
		body.collision_layer = 0
	var swinging := create_tween().set_trans(Tween.TRANS_SINE)
	swinging.tween_method(_leaves_at, 0.0 if shut else 1.0, 1.0 if shut else 0.0, 2.2)
	await swinging.finished
	for body: AnimatableBody3D in _bodies:
		body.collision_layer = 1
	if shut:
		await _drop_bar(true)
	_show()


func _drop_bar(down: bool) -> void:
	sound("rome_caesar_bar", Vector3(0, 1.3, 0.3), -3.0, 1.0 if down else 1.2)
	var moving := create_tween().set_trans(Tween.TRANS_SINE)
	moving.tween_property(_bar, "transform", Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(1.03, 1.26, 0.25)) if down else Transform3D(Basis.IDENTITY, Vector3(2.4, 0, 0.2)), 0.8)
	await moving.finished


func _show() -> void:
	_go.enabled = not _playing
	_stay.enabled = not _shut and not _playing
	_open_again.enabled = _shut and not _playing


## "Caesar shall go forth."
func go_forth() -> void:
	if _playing:
		return
	var robe := _robe()
	if robe != null and not robe.is_worn() and not _asked:
		_asked = true
		Captions.say(self, "In your nightgown? The robe is in the bedroom. Or ask again.", 4.4)
		return
	_playing = true
	_show()
	if _shut:
		await _swing(false)
		_playing = true
		_show()
	went = "forth"
	_keep()
	_outside.visible = true
	var dawn := create_tween()
	dawn.tween_property(_outside, "light_energy", 2.6, 6.0)
	sound("rome_caesar_strike", Vector3(1.0, 2.0, 3.0), -3.0)
	await _after(9.0)
	_voice.speak("rome_caesar/eight")
	await _after(3.4)
	_voice.speak("rome_caesar/thanks")
	await _after(4.2)
	sound("rome_caesar_trumpet", Vector3(0, 2.0, -4.0), -5.0)
	_voice.speak("rome_caesar/go_forth" if robe != null and robe.is_worn() else "rome_caesar/valiant")
	var rome := Rome.of(self)
	if rome != null:
		rome.set_storm(maxf(rome.storm, 0.85))
		rome.tell(&"caesar", {"did": "forth"})
	await _after(6.5)
	Captions.say(self, "Everybody goes. The house stands open. The lamps are still lit." if robe == null or robe.is_worn() else "Caesar goes forth in his nightgown. History is polite about it.", 5.5)
	fact("rome_went_forth")
	await _after(5.5)
	Rome.play(self, "2.2")
	var dusk := create_tween()
	dusk.tween_property(_outside, "light_energy", 0.0, 6.0)
	await dusk.finished
	_outside.visible = false
	_playing = false
	_show()


## "And for thy humour, I will stay at home."
func stay() -> void:
	if _playing or _shut:
		return
	_playing = true
	_show()
	went = "home"
	_keep()
	await _swing(true)
	_playing = true
	_show()
	_voice.speak("rome_caesar/stay_home")
	await _after(5.0)
	var rome := Rome.of(self)
	if rome != null:
		var from := rome.storm
		var calming := create_tween()
		calming.tween_method(func(storm: float) -> void: rome.set_storm(storm), from, minf(from, 0.12), 12.0)
		rome.tell(&"caesar", {"did": "home"})
	_pipe.play()
	await _after(6.0)
	Captions.say(self, "Eight o'clock comes and goes. Somebody knocks, and then does not.", 4.6)
	await _after(5.6)
	Captions.say(self, "The rain stops. Somewhere a senator eats his lunch with his own knife.", 5.0)
	await _after(6.0)
	Captions.say(self, "It is the fifteenth of March, and nothing happened. The play is three acts shorter." if not RomeCaesarHouse.has_heart(self) else "It is the fifteenth of March, and nothing happened. The beast has its heart, and so does he.", 6.0)
	fact("rome_stayed_home")
	await _after(6.0)
	Rome.play(self, "2.2")
	_playing = false
	_show()


func _after(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


func _keep() -> void:
	RomeCaesarHouse.memory(self)["went"] = went


func _robe() -> RomeCaesarRobe:
	for node: Node in get_parent().get_children():
		if node is RomeCaesarRobe:
			return node as RomeCaesarRobe
	return null


func capture() -> Dictionary:
	return {"went": went}


## The door is always found open again.
func restore(state: Dictionary) -> void:
	went = String(state.get("went", ""))
