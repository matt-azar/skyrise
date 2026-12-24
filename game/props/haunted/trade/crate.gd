extends HauntedProp
## A crate whose lid lifts off its straw.

const MODEL := "res://art/models/wooden_crate_01/wooden_crate_01.gltf"

var is_open := false

var _lid: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	var crate := (load(MODEL) as PackedScene).instantiate() as Node3D
	crate.position.y = 0.01
	add_child(crate)
	Blocks.light_from_probes(crate)
	_lid = crate.find_child("*lid*", true, false) as Node3D
	var inside := pivot(Vector3(0, 0.2, 0))
	for i: int in 26:
		var turn := i * 2.4
		tube([Vector3(cos(turn) * 0.3, 0.0, sin(turn) * 0.13), Vector3(cos(turn + 0.4) * 0.2, 0.03, sin(turn + 0.6) * 0.1), Vector3(cos(turn + 1.4) * 0.3, 0.01, sin(turn + 1.4) * 0.13)], 0.004, "#b49c5e r1", inside)
	for i: int in 4:
		tube([Vector3(-0.22 + i * 0.13, 0.04, -0.03), Vector3(-0.23 + i * 0.13, 0.05, 0.04), Vector3(-0.15 + i * 0.13, 0.05, 0.05), Vector3(-0.14 + i * 0.13, 0.04, -0.03)], 0.008, "haunted_brass", inside)
	lathe([Vector2(0.055, 0), Vector2(0.0, 0.16)], Vector3(0.24, 0.02, 0.0), "#8a2a3a r0.8", inside).rotation.z = 0.7
	ball(0.014, Vector3(0.128, 0.143, 0.0), "#d9c46a r0.9", inside)
	HauntedJoin.merge(inside, 10.0)
	_handle = handle("Open the crate", Vector3(0.84, 0.14, 0.44), Vector3(0, 0.32, 0), func(_by: Player) -> void: swing(not is_open))


func swing(now: bool, heard := true) -> void:
	is_open = now
	_handle.prompt = "Close the crate" if now else "Open the crate"
	var turn := -1.75 if now else 0.0
	if not heard:
		_lid.rotation.x = turn
		return
	sound("haunted_trade_lid_open" if now else "haunted_trade_lid_close", Vector3(0, 0.3, 0), -12.0, 1.4)
	create_tween().tween_property(_lid, ^"rotation:x", turn, 0.6).set_trans(Tween.TRANS_SINE)
	if now:
		Captions.say(self, "A dozen handles, one party hat. The slip only mentions the handles.")


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	swing(bool(state), false)
