class_name FreightClaim
extends Prop
## A claim ticket lying around. What it stands for is in data/basement_freight/claims.json.

const ID := &"freight_claim"
const FILE := "res://data/basement_freight/claims.json"

@export var number := "0417"
@export var standing := false

var _shown: Node3D
var _handle: Interactable

static var _all: Dictionary = {}


static func all() -> Dictionary:
	if _all.is_empty():
		_all = Building.read_json(FILE)
	return _all


static func claimed(id: String) -> bool:
	return Facts.has("freight_claimed:" + id)


static func held(id: String) -> Held:
	var item := Held.new(ID, "Claim ticket %s" % id, Vector3(0.09, 0.004, 0.13))
	item.data = {"number": id}
	item.pose = Transform3D(Basis.from_euler(Vector3(1.15, 0.12, 0)), Vector3(0.09, -0.12, -0.3))
	_card(item, id)
	return item


static func _card(parent: Node3D, id: String) -> void:
	var m := FreightMesh.new()
	m.look(0.0, 0.9).box(Vector3(0.09, 0.0015, 0.13), Vector3.ZERO, "#d98a5a")
	var plate := MeshInstance3D.new()
	plate.mesh = m.mesh()
	parent.add_child(plate)
	for line: Array in [["LOST AND FOUND", 0.0075, -0.05, "sign"], [id, 0.03, -0.022, "typed"], ["ONE ITEM", 0.007, 0.008, "sign"], ["Present at window. Ring bell.", 0.0062, 0.03, "sign"], ["Keep this ticket dry.", 0.0055, 0.048, "sign"]]:
		var label := Label3D.new()
		label.text = line[0]
		label.font = Lettering.font(line[3])
		label.font_size = 48
		label.pixel_size = float(line[1]) / 48.0
		label.outline_size = 0
		label.modulate = Color("3a1d16")
		label.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.0025, line[2]))
		label.visibility_range_end = 5.0
		parent.add_child(label)


func _ready() -> void:
	_shown = pivot(Vector3.ZERO)
	if standing:
		_shown.rotation.x = PI / 2.0 - 0.08
	_card(_shown, number)
	_handle = handle("Take the claim ticket", Vector3(0.16, 0.16, 0.16), Vector3(0, 0.03, 0), func(player: Player) -> void:
		if _shown.visible:
			Hands.of(player).take(held(number))
			sound("page", Vector3.ZERO, -12.0)
			_show(false))
	collision_layer = 0
	_show(not claimed(number) and not _in_hand())


func _show(here: bool) -> void:
	_shown.visible = here
	_handle.enabled = here


func _in_hand() -> bool:
	var item := Hands.carried(self) if get_tree().get_first_node_in_group(&"player") != null else null
	return item != null and item.id == ID and item.data.number == number
