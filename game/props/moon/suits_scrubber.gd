class_name MoonSuitsScrubber
extends MoonSuitsWorks
## Takes out what everybody breathes out. The left cartridge is spent, which is purple.

const SLOTS: Array[float] = [-0.36, 0.06]
const FRESH := "#e9e4cf r0.9"
const SPENT := "#7a5590 r0.9"
const SPARES := 3

## What is in each slot: "fresh", "spent" or nothing.
var slots: Array[String] = ["spent", "fresh"]

var _loads: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _spares: Array[Node3D] = []
var _rack: Interactable
var _bin: Interactable
var _hand: Node3D
var _shown := 0.6
var _hum: AudioStreamPlayer3D
var _look := 0.0


func _ready() -> void:
	sign_words("AIR", 0.065, Vector3(-0.5, 1.905, 0.478), PALE)
	sign_words("OUT WITH THE OLD", 0.045, Vector3(0.14, 1.905, 0.478), PALE)
	tape("LEFT LUNG", 0.02, Vector3(SLOTS[0], 1.02, 0.476))
	tape("RIGHT LUNG", 0.02, Vector3(SLOTS[1], 1.02, 0.476))
	_hand = needle(Vector3(0.45, 1.27, 0.478), 0.12, "CO2")
	for i: int in 2:
		_loads.append(pivot(Vector3(SLOTS[i], 1.23, 0.44)))
		_handles.append(handle("", Vector3(0.36, 0.36, 0.2), Vector3(SLOTS[i], 1.23, 0.52), func(player: Player) -> void: _use(i, player)))
	for i: int in SPARES:
		var spare := pivot(Vector3(-0.52 + 0.16 * i, 0.30, 0.50))
		_drum(spare, FRESH, 0.07)
		_spares.append(spare)
	tape("NEW", 0.03, Vector3(-0.36, 0.60, 0.478))
	_rack = handle("Take a new cartridge", Vector3(0.54, 0.46, 0.16), Vector3(-0.36, 0.38, 0.52), func(player: Player) -> void: _take_new(player))
	sign_words("SPENT", 0.055, Vector3(0.36, 0.565, 0.486), PALE)
	_bin = handle("Bin", Vector3(0.48, 0.56, 0.14), Vector3(0.36, 0.42, 0.52), func(_player: Player) -> void: _drop_in())
	_hum = loop("loop_moon_suits_fan", Vector3(0, 1.6, 0.4), -20.0, 7.0)
	remember()
	_show()
	join()


## A drum on its side, with its colored window and a handle on the end.
static func _drum(parent: Node3D, look: String, radius: float) -> void:
	for piece: Array in [[radius, 0.10, 0.0, "#b4b9bb r0.38 m0.75"], [radius * 0.72, 0.004, 0.052, look], [radius * 0.12, 0.02, 0.06, "#d2571e r0.5"]]:
		var node := MeshInstance3D.new()
		node.mesh = Blocks.cylinder_mesh(Vector3(piece[0] * 2.0, piece[1], piece[0] * 2.0), piece[3])
		node.rotation.x = PI / 2.0
		node.position.z = piece[2]
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		parent.add_child(node)
	var bar := MeshInstance3D.new()
	bar.mesh = Blocks.rounded_mesh(Vector3(radius * 1.3, radius * 0.18, 0.014), 0.005, "#d2571e r0.5")
	bar.position.z = 0.072
	bar.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(bar)


static func _held(is_fresh: bool) -> Held:
	var item := Held.new(&"cartridge:fresh" if is_fresh else &"cartridge:spent", "New cartridge" if is_fresh else "Spent cartridge", Vector3(0.24, 0.24, 0.14))
	item.pose = Transform3D(Basis.from_euler(Vector3(0.1, 0.35, 0)), Vector3(0.26, -0.36, -0.62))
	item.mass = 1.8
	var inside := Node3D.new()
	inside.position.y = 0.12
	item.add_child(inside)
	_drum(inside, FRESH if is_fresh else SPENT, 0.12)
	return item


func _use(slot: int, player: Player) -> void:
	var at := Vector3(SLOTS[slot], 1.23, 0.5)
	if slots[slot].is_empty():
		if Hands.has(self, "cartridge"):
			slots[slot] = "fresh" if Hands.has(self, "cartridge:fresh") else "spent"
			Hands.of(player).discard()
			sound("moon_suits_cartridge", at, -4.0)
			if slots == ["fresh", "fresh"]:
				MoonBase.enter(self, "suits_air")
				Captions.say(self, "It smells of nothing at all. Perfect.")
		else:
			Captions.say(self, "It wants a cartridge.")
			return
	else:
		var item := _held(slots[slot] == "fresh")
		slots[slot] = ""
		sound("moon_suits_cartridge", at, -4.0, 0.85)
		Hands.of(player).take(item)
	_show()


func _take_new(player: Player) -> void:
	sound("moon_suits_cup", Vector3(-0.36, 0.4, 0.5), -8.0, 0.7)
	if Hands.has(self, "cartridge:fresh"):
		Hands.of(player).discard()
	else:
		Hands.of(player).take(_held(true))
	_count()


func _drop_in() -> void:
	if not Hands.has(self, "cartridge"):
		Captions.say(self, "Eleven of them. One smells of lettuce.")
		return
	Hands.of(get_tree().get_first_node_in_group(&"player") as Player).discard()
	sound("moon_suits_cartridge", Vector3(0.36, 0.4, 0.5), -6.0, 0.7)
	_count()


func _show() -> void:
	for i: int in 2:
		for old: Node in _loads[i].get_children():
			old.queue_free()
		if not slots[i].is_empty():
			_drum(_loads[i], FRESH if slots[i] == "fresh" else SPENT, 0.155)
		_handles[i].prompt = {"fresh": "Pull the cartridge", "spent": "Pull the spent cartridge", "": "Push in a cartridge"}[slots[i]]
	_count()


func _count() -> void:
	_spares[SPARES - 1].visible = not Hands.has(self, "cartridge:fresh")
	_bin.prompt = "Bin the cartridge" if Hands.has(self, "cartridge") else "Look in the bin"
	_rack.prompt = "Put the cartridge back" if Hands.has(self, "cartridge:fresh") else "Take a new cartridge"


func _process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 0.3
		var near := is_near()
		if near:
			_count()
		if _hum.playing != (near and is_live(MoonSuitsBoard.AIR)):
			if _hum.playing:
				_hum.stop()
			else:
				_hum.play()
	var goal := 0.12 + 0.24 * float(slots.count("spent")) + 0.30 * float(slots.count("")) + (0.1 if not is_live(MoonSuitsBoard.AIR) else 0.0)
	_shown = lerpf(_shown, goal, 1.0 - exp(-0.8 * delta))
	point(_hand, _shown)


func capture() -> Array:
	return slots


func restore(state: Array) -> void:
	for i: int in mini(state.size(), 2):
		slots[i] = String(state[i])
	_show()
