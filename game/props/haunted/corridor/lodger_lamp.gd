extends Prop
## The lodger's oil lamp. There is something under it.

var on := true
var has_key := true

var _flame: HauntedFlame
var _switch: Interactable
var _key: Node3D


## A small brass key, lying down.
static func key() -> Node3D:
	var made := Node3D.new()
	var brass := Blocks.material("haunted_brass")
	var bow := PackedVector3Array(range(11).map(func(i: int) -> Vector3: return Vector3(sin(TAU * i / 10.0) * 0.007, 0, cos(TAU * i / 10.0) * 0.007 - 0.018)))
	Blocks.add_mesh(made, "Bow", HauntedShapes.tube(bow, 0.0014, brass, 6), Vector3(0, 0.002, 0))
	Blocks.add_mesh(made, "Stem", HauntedShapes.tube(PackedVector3Array([Vector3(0, 0, -0.011), Vector3(0, 0, 0.018)]), 0.0014, brass, 6), Vector3(0, 0.002, 0))
	Blocks.add_mesh(made, "Bit", Blocks.box_mesh(Vector3(0.006, 0.002, 0.005), "haunted_brass"), Vector3(0.003, 0.002, 0.0145))
	return made


func _ready() -> void:
	remember()
	_flame = HauntedFlame.add_to(self, Vector3(0, 0.255, 0), 1.3, 0.9, 4.5)
	_switch = handle("", Vector3(0.13, 0.36, 0.13), Vector3(0, 0.25, 0), func(_player: Player) -> void: _light(not on))
	_key = key()
	_key.position = Vector3(0.05, 0, 0.06)
	_key.rotation.y = 0.7
	add_child(_key)
	handle("Look under the lamp", Vector3(0.18, 0.08, 0.18), Vector3(0, 0.03, 0.01), _on_looked)
	_light(on, false)


func capture() -> Variant:
	return {"on": on, "key": has_key}


func restore(state: Variant) -> void:
	has_key = state.key
	_key.visible = has_key
	_light(state.on, false)


func _light(now: bool, heard := true) -> void:
	on = now
	_flame.lit = now
	_switch.prompt = "Turn down the lamp" if now else "Light the lamp"
	if heard:
		sound("hotel_match" if now else "hotel_snuff", Vector3(0, 0.2, 0), -12.0)


func _on_looked(player: Player) -> void:
	if not has_key: # It is always kept here, so it can never be lost.
		if Hands.has(self, "diary_key"):
			Hands.of(player).discard()
			has_key = true
			_key.visible = true
			return
		Captions.say(self, "A ring where a key was. And, on second thoughts, the key.")
	has_key = false
	_key.visible = false
	var held := Held.new(&"diary_key", "Small brass key", Vector3(0.03, 0.01, 0.05))
	var made := key()
	made.scale = Vector3.ONE * 1.6
	held.add_child(made)
	held.pose = Transform3D(Basis.from_euler(Vector3(1.1, 0.5, 0)), Vector3(0.14, -0.14, -0.34))
	sound("hotel_key", Vector3.ZERO, -8.0, 1.3)
	Hands.of(player).take(held)
