extends Prop
## The station's computer. It fills the end of the room and knows a few things,
## which it punches on a card for whoever presses the button.

const CARDS: Array[Array] = [
	["EARTHRISE.  LOOK SOUTH.", "BRING A CHAIR."], ["HEADCOUNT: 6.  PLATES: 7.", "CHECKED TWICE."], ["TWO PLUS TWO: 4.", "TIME TAKEN: 2.1 SECONDS."],
	["LUNCH FOR ONE, IN THE GALLEY.", "SEE S.A. ABOUT THE LETTUCE."], ["WEIGHT ON THE EARTH: YOURS.", "WEIGHT HERE: A SIXTH OF IT."], ["THE SPARE KEY IS WHERE", "IT ALWAYS IS."],
]
const SLOT := Vector3(0.52, 1.0, 0.36)
const THINKS := 2.6

var asked := 0
var is_thinking := false

var _lamps: ShaderMaterial
var _reels: Array[Node3D] = []
var _speed := 0.0
var _card: Node3D
var _print: Label3D
var _take: Interactable


func _ready() -> void:
	remember()
	_lamps = ShaderMaterial.new()
	_lamps.shader = load("res://game/props/moon/control_lamps.gdshader")
	var bank := QuadMesh.new()
	bank.size = Vector2(0.56, 0.24)
	bank.material = _lamps
	part(bank, Vector3(0.52, 1.52, 0.352))
	for i: int in 4:
		var reel := pivot(Vector3(-0.72 + (i % 2) * 0.46 + 0.02, 1.62 - (i / 2) * 0.4, 0.345))
		cylinder(0.145, 0.012, Vector3(0, 0, 0.006), "#dfe2dc r0.35 a0.98", reel).rotation.x = PI / 2.0
		cylinder([0.12, 0.08, 0.1, 0.11][i], 0.018, Vector3(0, 0, 0.012), "#3a2a22 r0.5", reel).rotation.x = PI / 2.0
		cylinder(0.04, 0.026, Vector3(0, 0, 0.014), "#d2571e r0.5" if i % 2 == 0 else "#8fa392 r0.5", reel).rotation.x = PI / 2.0
		for k: int in 3:
			var slot := pivot(Vector3(0, 0, 0.022), reel)
			slot.rotation.z = TAU * k / 3.0
			box(Vector3(0.012, 0.05, 0.002), Vector3(0, 0.082, 0), "#dfe2dc r0.35", slot)
		_reels.append(reel)
	cylinder(0.028, 0.03, Vector3(0.7, 1.22, 0.35), "#d2571e r0.45").rotation.x = PI / 2.0
	words("ASK", 0.022, Vector3(0.7, 1.275, 0.343), Color("2a2d2e"), "sign")
	words("STILLWATER COMPUTING MACHINE", 0.02, Vector3(0.44, 1.275, 0.343), Color("2a2d2e"), "sign")
	words("be nice to it - Ed", 0.026, Vector3(0.36, 1.2, 0.343), Color("25356b"), "hand")
	handle("Ask the computer something", Vector3(0.16, 0.18, 0.12), Vector3(0.7, 1.23, 0.36), func(_who: Player) -> void: ask()).name = "Ask"
	box(Vector3(0.24, 0.012, 0.02), SLOT, "#101112 r0.5")
	_card = pivot(SLOT + Vector3(0, 0, 0.02))
	_card.rotation.x = 0.9
	box(Vector3(0.21, 0.002, 0.1), Vector3(0, 0, 0.05), "#ead9a4 r0.85", _card)
	_print = words("", 0.0125, Vector3(0, 0.0018, 0.05), Color("26241f"), "typed", _card)
	_print.rotation.x = -PI / 2.0
	for i: int in 18:
		box(Vector3(0.003, 0.0006, 0.007), Vector3(-0.09 + i * 0.0105, 0.0012, 0.016 + (i * 7 % 3) * 0.004), "#101112 r0.5", _card)
	_take = handle("Take the card", Vector3(0.24, 0.1, 0.14), SLOT + Vector3(0, -0.02, 0.06), _take_card)
	_take.name = "Card"
	_put(false)


func capture() -> Variant:
	return asked


func restore(state: Variant) -> void:
	asked = int(state)


func ask() -> void:
	if is_thinking:
		return
	is_thinking = true
	_put(false)
	sound("moon_control_detent", SLOT)
	sound("moon_control_think", Vector3(0, 1.5, 0.3))
	_lamps.set_shader_parameter(&"busy", 1.0)
	create_tween().tween_property(self, "_speed", 9.0, 0.5)
	get_tree().create_timer(THINKS).timeout.connect(func() -> void:
		if not is_inside_tree():
			return
		is_thinking = false
		_lamps.set_shader_parameter(&"busy", 0.0)
		create_tween().tween_property(self, "_speed", 0.0, 0.8)
		var card := CARDS[asked % CARDS.size()]
		asked += 1
		_print.text = "%s\n%s" % card
		_put(true)
		sound("moon_control_card", SLOT)
		Captions.say(self, "%s %s" % card))


func _put(out: bool) -> void:
	_card.visible = out
	_take.enabled = out
	_take.collision_layer = Interactable.LAYER if out else 0


func _take_card(who: Player) -> void:
	var held := Held.new(&"moon_punch_card", "Punched card", Vector3(0.21, 0.02, 0.1))
	held.verb = "Read"
	var said := _print.text.replace("\n", " ")
	held.on_use = func(_by: Player) -> void: Captions.say(held, said)
	box(Vector3(0.21, 0.002, 0.1), Vector3.ZERO, "#ead9a4 r0.85", held)
	var copy := words(_print.text, 0.0125, Vector3(0, 0.0018, 0), Color("26241f"), "typed", held)
	copy.rotation.x = -PI / 2.0
	held.pose = Transform3D(Basis(Vector3.RIGHT, 0.95), Vector3(0.1, -0.2, -0.42))
	Hands.of(who).take(held)
	_put(false)


func _process(delta: float) -> void:
	for i: int in _reels.size():
		_reels[i].rotation.z -= delta * _speed * (1.0 + 0.2 * i)
