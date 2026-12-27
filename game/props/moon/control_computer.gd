extends Prop
## The station's computer. It fills the end of the room. A button
## makes it punch a card with a fact about the station.

const CARDS: Array[Array] = [
	["DISTANCE TO THE EARTH:", "244,000 MILES"], ["GRAVITY AT THIS STATION:", "ONE SIXTH OF THE EARTH'S"], ["ELEVATION OF THE SUN:", "11 DEGREES"],
	["RADIO DELAY TO THE EARTH:", "1.3 SECONDS EACH WAY"], ["LENGTH OF A LUNAR DAY:", "29.5 EARTH DAYS"], ["DATE IN HOUSTON:", "SUNDAY, JULY 20, 1969"],
]
const SLOT := Vector3(0.6, 1.05, 0.325)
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
	bank.size = Vector2(0.505, 0.226)
	bank.material = _lamps
	part(bank, Vector3(0.645, 1.665, 0.318))
	for i: int in 4:
		var reel := pivot(Vector3([-0.788, -0.502, -0.143, 0.143][i], 1.7, 0.316))
		MoonControlParts.add(self, "reel_%d" % [0, 2, 1, 2][i], Vector3.ZERO, reel)
		_reels.append(reel)
	MoonControlParts.add(self, "press", Vector3(0.835, 1.325, 0.31))
	handle("Print a card", Vector3(0.16, 0.18, 0.12), Vector3(0.835, 1.33, 0.33), func(_who: Player) -> void: ask()).name = "Ask"
	_card = pivot(SLOT)
	_card.rotation.x = 0.27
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
		sound("moon_control_card", SLOT))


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
