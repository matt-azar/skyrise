class_name CathedralTreasuryCopy
extends Prop
## A copy of one of the treasures, for visitors to pick up and turn over. It can be put back on
## its place on the table from anywhere in the room.

@export var model := "chalice_pewter"
@export var title := "Chalice"
@export var size := Vector3(0.14, 0.24, 0.14)
@export var grow := 1.0
## Degrees, for a thing that lies down.
@export var lying := Vector3.ZERO

var item: Held

var _handle: Interactable


func _ready() -> void:
	item = Held.new(StringName("cathedral_treasury_" + model), title, size)
	item.precious = true
	item.mass = 0.9
	item.pose = Transform3D(Basis.from_euler(Vector3(0.12, 0.5, 0.0)), Vector3(0.2, -0.3 - size.y * 0.25, -0.5))
	var path: String = CathedralTreasuryCase.MODELS % [model, model]
	var scan := (load(path) as PackedScene).instantiate() as Node3D
	scan.scale = Vector3.ONE * grow
	item.add_child(scan)
	add_child(item)
	item.rotation_degrees = lying
	_handle = handle("", size + Vector3.ONE * 0.03, Vector3(0, size.y / 2.0, 0), _use)
	if lying != Vector3.ZERO:
		(_handle.get_child(0) as Node3D).rotation_degrees = lying
	_name()


func _name() -> void:
	_handle.prompt = ("Put back the " if item.get_parent() != self else "Pick up the ") + title.to_lower()


func _use(player: Player) -> void:
	var hands := Hands.of(player)
	var from := item.get_parent()
	if from == self:
		hands.take(item)
	else:
		if hands.item == item:
			hands.give()
		else: # Put down somewhere. It comes back by itself.
			from.remove_child(item)
			from.queue_free()
		item.transform = Transform3D(Basis.from_euler(lying * PI / 180.0), Vector3.ZERO)
		add_child(item)
		Blocks.light_from_probes(item)
	sound("cathedral_treasury_silver", Vector3.ZERO, -14.0, 1.3)
	_name()
