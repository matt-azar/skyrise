class_name HospitalChildrenBassinet
extends HospitalChildrenProp
## A newborn's bassinet. The newborns are knitted, asleep, and may be picked up,
## weighed and put to bed again. The frame is the prop's boxes; the basket swings.

const GROUP := &"hospital_children_bassinets"
const KIND := "hospital_newborn"
const HANGS := 0.93 # Where the basket turns.

@export var newborn := "" ## Who lives here.

var who := ""

var _basket: Node3D
var _baby: Node3D
var _swing := 0.0
var _time := 0.0
var _hold: Interactable
var _blanket: MeshInstance3D


static func about(id: String) -> Dictionary:
	return Building.read_json(HospitalChildrenToy.DATA).newborns.get(id, {})


## A newborn to carry.
static func make(id: String) -> Held:
	var held := Held.new(KIND + ":" + id, "Knitted " + id, Vector3(0.14, 0.13, 0.22))
	model("knits", held, [id])
	held.pose = Transform3D(Basis(Vector3.UP, PI - 0.5), Vector3(0.2, -0.27, -0.46))
	held.data["pounds"] = about(id).get("pounds", 1.0)
	held.verb = "Hush"
	held.on_use = func(_by: Player) -> void:
		Captions.say(held, ["It was already asleep.", "It sighs. Wool does that.", "You are doing very well."].pick_random())
	return held


## Which newborn the player carries, or "".
static func carried(from: Node) -> String:
	var item := Hands.carried(from)
	return String(item.id).get_slice(":", 1) if item != null and String(item.id).begins_with(KIND + ":") else ""


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	_basket = pivot(Vector3(0, HANGS, 0))
	var steel := "#b9bcbc r0.28 m0.85"
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.018, 0.17, 0.74), 0.008, Vector3(side * 0.225, -0.1, 0), "#ece9de r0.22", _basket)
		rounded(Vector3(0.45, 0.17, 0.018), 0.008, Vector3(0, -0.1, side * 0.37), "#ece9de r0.22", _basket)
		tube([Vector3(side * 0.226, -0.012, -0.37), Vector3(side * 0.226, -0.012, 0.37)], 0.009, steel, _basket)
		tube([Vector3(-0.226, -0.012, side * 0.371), Vector3(0.226, -0.012, side * 0.371)], 0.009, steel, _basket)
	box(Vector3(0.43, 0.012, 0.73), Vector3(0, -0.18, 0), "#ece9de r0.3", _basket)
	rounded(Vector3(0.42, 0.055, 0.71), 0.022, Vector3(0, -0.148, 0), "#f4f0e4 r0.95", _basket)
	_blanket = model("bedding", _basket, ["small"])["small"]
	# The card at the foot.
	rounded(Vector3(0.15, 0.1, 0.006), 0.003, Vector3(0, -0.09, 0.384), "#f3ecd8 r0.8", _basket)
	var card := words(String(about(newborn).get("card", "RESERVED")), 0.0165, Vector3(0, -0.09, 0.3885), INK, "typed", _basket)
	card.line_spacing = -6.0
	card.visibility_range_end = 6.0
	_hold = handle("", Vector3(0.36, 0.2, 0.42), Vector3(0, -0.06, -0.08), _lift_or_lay, _basket)
	handle("Rock the bassinet", Vector3(0.5, 0.2, 0.16), Vector3(0, -0.06, 0.31), func(_by: Player) -> void: rock(), _basket)
	who = newborn
	_show()
	set_process(false)


## A newborn left somewhere else is back in its own bed next time.
func capture() -> Variant:
	if not who.is_empty() or newborn.is_empty():
		return who
	for other: Node in get_tree().get_nodes_in_group(GROUP):
		if (other as HospitalChildrenBassinet).who == newborn:
			return ""
	return newborn


func restore(state: Variant) -> void:
	who = String(state) if state is String else newborn
	_show()


func rock() -> void:
	_swing = 1.0
	set_process(true)


func _lift_or_lay(by: Player) -> void:
	if who.is_empty():
		var id := carried(self)
		if id.is_empty():
			say("Warm. Made up for somebody who is not here yet." if newborn.is_empty() else "Warm, and empty.")
			return
		Hands.of(by).discard()
		who = id
		_swing = 0.4
		set_process(true)
		say("Asleep before it was down." if id == newborn or newborn.is_empty() else "Not its own bed. It does not seem to mind.")
	else:
		if Hands.carried(self) != null and not carried(self).is_empty():
			say("One at a time.")
			return
		var id := who
		who = ""
		Hands.of(by).take(make(id))
		say(String(about(id).pick))
	sound(P + "cloth", _basket.position, -10.0, 1.2)
	_show()


func _show() -> void:
	if _baby != null:
		_baby.queue_free()
		_baby = null
	if not who.is_empty():
		_baby = pivot(Vector3(0, -0.122, -0.13), _basket)
		model("knits", _baby, [who])
	_blanket.position = Vector3(0, -0.108 if not who.is_empty() else -0.112, 0.0)
	_blanket.scale = Vector3.ONE if not who.is_empty() else Vector3(1.25, 0.35, 1.1)
	_hold.prompt = "Pick up the " + who if not who.is_empty() else "Lay somebody down"


func _process(delta: float) -> void:
	_time += delta
	_swing = move_toward(_swing, 0.0, delta * 0.16)
	_basket.rotation.z = sin(_time * 2.6) * 0.13 * _swing
	if _swing <= 0.0:
		set_process(false)
