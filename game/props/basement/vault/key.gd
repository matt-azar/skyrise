class_name VaultKey
extends Prop
## The key to one safe deposit box, or the guard's (box 0). It hangs on a hook, or
## lies where somebody left it. It comes back if it was lost or its box is shut.

const USED := "vault:key_used_%d"

@export var box_number := 62
@export var hangs := true

var _shown: Node3D
var _handle: Interactable


func _ready() -> void:
	add_to_group(&"vault_keys")
	if hangs:
		tube([Vector3(0, 0.02, 0), Vector3(0, 0.02, 0.02), Vector3(0, 0.03, 0.025)], 0.0025, "hotel_brass")
	_shown = pivot(Vector3(0, 0, 0.018) if hangs else Vector3(0, 0.004, 0))
	if not hangs:
		_shown.rotation = Vector3(-PI / 2.0, 0.4, 0)
	_build(_shown, box_number)
	_handle = handle("Take the guard's key" if box_number == 0 else "Take key %d" % box_number, Vector3(0.09, 0.15, 0.06) if hangs else Vector3(0.12, 0.05, 0.14), Vector3(0, -0.03, 0.02) if hangs else Vector3(0, 0.02, 0), _take)
	Blocks.light_from_probes(self)
	_show(not _is_away())


static func held(number: int) -> Held:
	var item := Held.new(StringName("vault_key:%d" % number), "Guard's key" if number == 0 else "Key %d" % number, Vector3(0.05, 0.02, 0.1))
	item.data["box"] = number
	item.pose = Transform3D(Basis(Vector3.RIGHT, 0.15) * Basis(Vector3.UP, -0.3), Vector3(0.15, -0.16, -0.36))
	_build(item, number)
	return item


func _is_away() -> bool:
	if box_number > 0 and Facts.value(USED % box_number, false):
		return true
	if box_number == 0 and VaultGuardLock.is_turned(self):
		return true
	return Hands.has(self, "vault_key") and int(Hands.carried(self).data["box"]) == box_number


func _take(player: Player) -> void:
	Hands.of(player).take(held(box_number))
	sound("bowling_key", Vector3.ZERO, -8.0)
	_show(false)


func _show(here: bool) -> void:
	_shown.visible = here
	_handle.enabled = here


func _physics_process(_delta: float) -> void:
	if (Engine.get_physics_frames() + box_number) % 45 == 0:
		_show(not _is_away())


static func _build(parent: Node3D, number: int) -> void:
	var metal := "hotel_brass" if number > 0 else "steel"
	var made: Array[MeshInstance3D] = []
	for part: Array in [[Vector3(0.007, 0.05, 0.003), Vector3(0, -0.035, 0)], [Vector3(0.012, 0.004, 0.003), Vector3(0.006, -0.05, 0)], [Vector3(0.01, 0.004, 0.003), Vector3(0.005, -0.058, 0)]]:
		var bit := MeshInstance3D.new()
		bit.mesh = Blocks.box_mesh(part[0], metal)
		bit.position = part[1]
		made.append(bit)
	var bow := MeshInstance3D.new()
	bow.mesh = Blocks.cylinder_mesh(Vector3(0.026, 0.003, 0.026), metal)
	bow.rotation.x = PI / 2.0
	made.append(bow)
	var tag := MeshInstance3D.new()
	tag.mesh = Blocks.box_mesh(Vector3(0.034, 0.024, 0.0015), "#e8dfc4 r0.6" if number > 0 else "#a03028 r0.5")
	tag.position = Vector3(0.022, -0.012, 0.004)
	made.append(tag)
	for node: MeshInstance3D in made:
		parent.add_child(node)
	var label := Label3D.new()
	label.text = "GUARD" if number == 0 else str(number)
	label.font = Lettering.font("typed")
	label.font_size = 48
	label.pixel_size = 0.00021 if number == 0 else 0.0003
	label.outline_size = 0
	label.modulate = Color("f4ecd8") if number == 0 else Color("2a2622")
	label.position = Vector3(0.022, -0.012, 0.0052)
	parent.add_child(label)
