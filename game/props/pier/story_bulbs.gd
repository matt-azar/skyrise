extends Prop
## A crate of old bulbs, good and dead together, a box to try them in, and a row of
## sockets above the bench. Bulbs screwed in are kept.

const EMPTY := -1
const DEAD := 0
const GOOD := 1
const TESTER := 5
const PLACES: Array[Vector3] = [Vector3(-0.6, 0.985, -0.22), Vector3(-0.3, 0.985, -0.22), Vector3(0, 0.985, -0.22), Vector3(0.3, 0.985, -0.22), Vector3(0.6, 0.985, -0.22), Vector3(0.02, 0.16, 0)]
const LIT := "#ffcf86 r0.3 g3.2"
const DARK := "#8d8a80 r0.15 m0.1"

var sockets: Array = [GOOD, EMPTY, DEAD, EMPTY, GOOD, EMPTY]

var _glass: Array[MeshInstance3D] = []
var _handles: Array[Interactable] = []
var _light: OmniLight3D


func _ready() -> void:
	remember()
	var crate := BowlingAssembly.new()
	for i: int in 9: # In straw
		var at := Vector3(-0.53 + (i % 3) * 0.11, 0.055 + (i % 2) * 0.01, -0.075 + (i / 3) * 0.075)
		crate.ball(Vector3(0.052, 0.052, 0.062), at, DARK, Vector3(i * 31 % 40 - 20, i * 57 % 360, 0), 10)
		crate.cylinder(0.011, 0.022, at + Vector3(sin(i * 57.0) * 0.036, 0.002, cos(i * 57.0) * 0.036), "#a8874a r0.4 m0.8", Vector3(90, rad_to_deg(i * 57.0), 0), 8)
	crate.box(Vector3(0.34, 0.03, 0.24), Vector3(-0.42, 0.028, 0), "#a8935c r1")
	part(crate.build(), Vector3.ZERO)
	handle("Take a bulb", Vector3(0.36, 0.13, 0.26), Vector3(-0.42, 0.06, 0), _take)
	for i: int in PLACES.size():
		var up := 1.0 if i == TESTER else -1.0
		var glass := ball(0.03, PLACES[i] + Vector3(0, up * 0.04, 0), DARK)
		glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_glass.append(glass)
		_handles.append(handle("", Vector3(0.12, 0.14, 0.12), PLACES[i] + Vector3(0, up * 0.03, 0), _use.bind(i)))
	_light = lamp(Vector3(0, 0.85, -0.1), Color("ffc981"), 0.0, 2.6)
	_show()
	PierStoryModels.fade(self, 14.0)


func capture() -> Variant:
	return sockets


func restore(state: Variant) -> void:
	sockets = (state as Array).map(func(bulb: float) -> int: return int(bulb))
	_show()


func lit() -> int:
	return sockets.slice(0, TESTER).count(GOOD)


func _show() -> void:
	for i: int in PLACES.size():
		var bulb := int(sockets[i])
		_glass[i].visible = bulb != EMPTY
		_glass[i].material_override = Blocks.material(LIT if bulb == GOOD else DARK)
		_handles[i].prompt = ("Try a bulb" if i == TESTER else "Screw in a bulb") if bulb == EMPTY else "Take the bulb out"
	_light.light_energy = 0.16 * lit()
	_light.visible = lit() > 0


func _take(player: Player) -> void:
	_give(player, GOOD if randf() < 0.55 else DEAD)


func _give(player: Player, kind: int) -> void:
	sound("clink", Vector3(0, 0.2, 0), -16.0, 1.5)
	var held := Held.new(&"pier_bulb", "Bulb", Vector3(0.06, 0.09, 0.06))
	held.data["kind"] = kind
	held.verb = "Shake"
	var art := BowlingAssembly.new()
	art.ball(Vector3.ONE * 0.06, Vector3(0, 0.055, 0), DARK)
	art.cylinder(0.013, 0.03, Vector3(0, 0.014, 0), "#a8874a r0.4 m0.8", Vector3.ZERO, 12)
	var body := MeshInstance3D.new()
	body.mesh = art.build()
	held.add_child(body)
	held.pose = Transform3D(Basis(Vector3.BACK, 0.3), Vector3(0.14, -0.19, -0.36))
	held.on_use = func(by: Player) -> void:
		var tween := held.create_tween()
		for i: int in 5:
			tween.tween_property(held, "rotation:z", 0.3 + 0.25 * (1 - i % 2 * 2) * (1.0 - i / 5.0), 0.06)
		Sounds.play(held, "pier_story_shake", Vector3.ZERO, -18.0, 1.8 if kind == DEAD else 1.0)
		Captions.say(by, "It rattles." if kind == DEAD else "It does not rattle.")
	Hands.of(player).take(held)


func _use(player: Player, i: int) -> void:
	if int(sockets[i]) != EMPTY:
		var kind := int(sockets[i])
		sockets[i] = EMPTY
		_show()
		sound("pier_story_bulb", PLACES[i], -8.0, 0.9)
		_give(player, kind)
		return
	var held := Hands.carried(self)
	if held == null or held.id != &"pier_bulb":
		Captions.say(self, "The socket is empty. There is a crate of bulbs on the bench.")
		return
	sockets[i] = int(held.data["kind"])
	Hands.of(player).discard()
	sound("pier_story_bulb", PLACES[i], -6.0)
	_show()
	if i != TESTER and lit() == TESTER:
		fact("pier_bulbs")
		Captions.say(self, "All five bulbs are lit.")
