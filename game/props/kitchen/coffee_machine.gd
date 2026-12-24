extends KitchenProp
## Bean to cup. Put something under the spout, point at a drink and press.

const REST := Vector3(0, 0.032, 0.115)
const SPOUT := Vector3(0, 0.205, 0.115)
const FILL_SPEED := 0.2 # Of a cup each second.

var cup: KitchenCup
var pouring := false

var _spot: Interactable
var _buttons: Array[Interactable] = []
var _streams: Array[MeshInstance3D] = []
var _paint := StandardMaterial3D.new()
var _screen: Label3D
var _noise: AudioStreamPlayer3D
var _grind: AudioStreamPlayer3D
var _choice: Dictionary = {}
var _wait := 0.0
var _to := 0.0


func _ready() -> void:
	remember()
	watch(3.0, Vector3.ZERO)
	_spot = handle("", Vector3(0.15, 0.17, 0.14), REST + Vector3(0, 0.08, 0.02), _use_spot)
	var drinks: Array = Kitchen.data().coffee
	for i: int in drinks.size():
		var at := Vector3(-0.068 + (i % 2) * 0.136, 0.337 - floorf(i / 2.0) * 0.04, 0.1935)
		var face := box(Vector3(0.128, 0.034, 0.003), at, "#24272a r0.35")
		face.name = "Button%d" % i
		words(drinks[i].name, 0.0155, at + Vector3(0, 0, 0.0025), Color("ffb550"), "sign")
		_buttons.append(handle(drinks[i].name, Vector3(0.13, 0.037, 0.02), at, func(_player: Player) -> void: choose(i)))
	_screen = words("READY", 0.017, Vector3(0, 0.378, 0.195), Color("ffae42"), "terminal")
	_paint.roughness = 0.1
	for side: float in [-1.0, 1.0]:
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.0022
		mesh.bottom_radius = 0.0018
		mesh.height = 1.0
		mesh.material = _paint
		var stream := part(mesh, SPOUT + Vector3(side * 0.011, 0, 0))
		stream.hide()
		_streams.append(stream)
	_noise = loop("loop_coffee", SPOUT, -8.0, 10.0)
	_grind = loop("loop_grinder", Vector3(0, 0.35, 0), -9.0, 14.0)


func _busy() -> bool:
	return pouring


func _use_spot(player: Player) -> void:
	if pouring:
		return
	var hands := Hands.of(player)
	if cup != null:
		var out := cup
		cup = null
		remove_child(out)
		hands.take(out)
		sound("clink", REST, -14.0, 1.1)
	elif hands.item is KitchenCup:
		put_under(hands.give() as KitchenCup)
		sound("clink", REST, -12.0, 0.9)
	_describe()


func put_under(new_cup: KitchenCup) -> void:
	cup = new_cup
	add_child(cup)
	cup.transform = Transform3D(Basis(Vector3.UP, 0.5), REST)
	Blocks.light_from_probes(cup)


func choose(which: int) -> void:
	if pouring:
		return
	sound("button", _buttons[which].position, -10.0, 1.3)
	var press := get_node("Button%d" % which) as Node3D
	var tween := create_tween()
	tween.tween_property(press, "position:z", 0.191, 0.06)
	tween.tween_property(press, "position:z", 0.1935, 0.12)
	var held := Hands.carried(self)
	if cup == null and held is KitchenCup: # Saves a step.
		put_under(Hands.of(Kitchen.player_near(self)).give() as KitchenCup)
	if cup == null:
		_say("NO CUP")
		sound("wrong", SPOUT, -16.0, 1.4)
		return
	if cup.is_full():
		_say("CUP FULL")
		sound("wrong", SPOUT, -16.0, 1.4)
		return
	_choice = Kitchen.data().coffee[which]
	_to = minf(cup.level() + float(_choice.fills), 0.96)
	_wait = 1.3 if _choice.get("beans", true) else 0.3
	pouring = true
	if _wait > 1.0:
		_grind.play()
	_say("...")
	_paint.albedo_color = Color(String(_choice.tint))
	wake()
	_describe()


func _say(text: String) -> void:
	_screen.text = text


func _process(delta: float) -> void:
	_describe()
	if not pouring:
		return
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_grind.stop()
			_noise.play()
		return
	cup.pour(_choice.drink, Color(String(_choice.tint)), minf(FILL_SPEED * delta, _to - cup.level()), true)
	var low := REST.y + KitchenCup.FLOOR + cup.level() * cup.size.y * 0.85
	for stream: MeshInstance3D in _streams:
		stream.show()
		stream.scale.y = SPOUT.y - low
		stream.position.y = (SPOUT.y + low) / 2.0
	_say("%d%%" % roundi(100.0 * cup.level()))
	_noise.pitch_scale = 0.9 + 0.35 * cup.level()
	if cup.level() >= _to - 0.001:
		_finish()


func _finish() -> void:
	pouring = false
	_noise.stop()
	_grind.stop()
	for stream: MeshInstance3D in _streams:
		stream.hide()
	_say("ENJOY")
	sound("beep", SPOUT, -12.0, 1.4)
	fact("coffee:" + String(_choice.drink))
	wake()
	_describe()


func _describe() -> void:
	var held := Hands.carried(self) if is_inside_tree() else null
	_spot.enabled = not pouring and (cup != null or held is KitchenCup)
	if cup != null:
		_spot.prompt = "Take " + cup.title.to_lower()
	elif _spot.enabled:
		_spot.prompt = "Put %s under the spout" % held.title.to_lower()


func capture() -> Variant:
	return {"cup": Kitchen.pack(cup)} if cup != null else {}


func restore(state: Variant) -> void:
	if cup == null and state.has("cup"):
		put_under(Kitchen.unpack(state.cup) as KitchenCup)
