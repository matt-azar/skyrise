extends Prop
## The key cabinet. Take a key from its hook, or hang the one you are carrying.

const Kit := preload("res://game/props/mall/magic/kit.gd")
const HOOKS: Array[String] = ["FOUNTAIN", "MUZAK", "LOCKER 6", "SANTA'S BOX", "ROOF", "LEVEL 15", "LEVEL 16", "LEVEL 17", "LEVEL 18", "SPARE", "SPARE'S SPARE", "NO IDEA"]
const EMPTY := 8 # Level 18's key is out. Its hook is still swinging.

var taken: Array[int] = [EMPTY]

var _keys: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _swing: Node3D


func _ready() -> void:
	remember()
	for i: int in HOOKS.size():
		var at := Vector3(-0.255 + (i % 4) * 0.17, 0.19 - (i / 4) * 0.21, 0.02)
		var key := pivot(at)
		part(key_mesh(i), Vector3(0, -0.055, 0), key)
		_keys.append(key)
		_handles.append(handle("", Vector3(0.12, 0.16, 0.05), at + Vector3(0, -0.04, 0.0), func(player: Player) -> void: _touch(i, player)))
	var tag := Kit.Join.new()
	tag.tube([Vector3.ZERO, Vector3(0.012, -0.012, 0), Vector3(0, -0.026, 0), Vector3(-0.012, -0.012, 0), Vector3.ZERO], 0.0012, "chrome", 5)
	_swing = pivot(Vector3(-0.255, -0.23, 0.022))
	part(tag.done(), Vector3.ZERO, _swing)
	_show_keys()


func capture() -> Variant:
	return taken


func restore(state: Variant) -> void:
	taken.clear()
	for number: Variant in state as Array:
		taken.append(int(number))
	_show_keys()


func _process(_delta: float) -> void:
	if Kit.distance(self) < 4.0:
		_swing.rotation.z = sin(Time.get_ticks_msec() * 0.0042) * 0.35


static func key_mesh(number: int) -> ArrayMesh:
	var join := Kit.Join.new()
	var metal: String = ["brass", "chrome", "brass", "#8a6a3a r0.4 m0.7"][number % 4]
	join.cylinder(0.013, 0.003, Vector3(0, 0.03, 0), metal, Vector3(PI / 2.0, 0, 0))
	join.box(Vector3(0.005, 0.045, 0.003), Vector3(0, 0.0, 0), metal)
	for i: int in 3:
		join.box(Vector3(0.008, 0.004, 0.003), Vector3(0.005, -0.02 + i * 0.008, 0), metal)
	join.box(Vector3(0.026, 0.04, 0.003), Vector3(0.0, -0.012, 0.006), ["#d86c9c r0.6", "#58e0d8 r0.6", "#f0b040 r0.6"][number % 3], Vector3(0, 0, 0.12))
	return join.done()


func _touch(number: int, player: Player) -> void:
	var hands := Hands.of(player)
	if hands.item != null and String(hands.item.id) == "mall_key:%d" % number:
		hands.discard()
		taken.erase(number)
		sound("mall_magic_keys", Vector3.ZERO, -12.0, 1.2)
	elif number == EMPTY and taken.has(number):
		Captions.say(self, "Somebody has it out. The hook is still swinging.")
	elif not taken.has(number):
		taken.append(number)
		var held := Held.new(StringName("mall_key:%d" % number), "Key: " + HOOKS[number].capitalize().replace("S B", "s B").replace("S S", "s S"), Vector3(0.05, 0.015, 0.08))
		var shape := part(key_mesh(number), Vector3(0, 0.008, 0), held)
		shape.rotation.x = -PI / 2.0
		shape.scale = Vector3.ONE * 1.5
		held.pose = Transform3D(Basis.from_euler(Vector3(0.9, 0.3, 0)), Vector3(0.15, -0.18, -0.4))
		held.verb = "Jingle"
		held.on_use = func(_player: Player) -> void: Sounds.play(held, "mall_magic_keys", Vector3.ZERO, -8.0)
		hands.take(held)
		sound("mall_magic_keys", Vector3.ZERO, -10.0)
	else:
		Captions.say(self, "You have it somewhere.")
	_show_keys()


func _show_keys() -> void:
	for i: int in HOOKS.size():
		_keys[i].visible = not taken.has(i)
		_handles[i].prompt = "Hook: " + HOOKS[i].capitalize() if taken.has(i) else "Key: " + HOOKS[i].capitalize()
