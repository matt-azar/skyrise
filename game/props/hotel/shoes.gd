class_name HotelShoes
extends Prop
## A pair of shoes left out to be polished. Once they are, their owner takes them
## in while nobody is looking and leaves a card.

const PATIENCE := 9 # Looks behind the player's back before they are taken in.

var collected := false
var taken := false
var thanked := false

var _pair: Node3D
var _handle: Interactable
var _back: Interactable
var _waited := 0
var _card: Document


func _ready() -> void:
	remember()
	_pair = _make_pair(self)
	_handle = handle("Pick up the shoes", Vector3(0.32, 0.16, 0.34), Vector3(0, 0.08, 0), _take, _pair)
	_back = handle("Put the shoes back", Vector3(0.5, 0.3, 0.45), Vector3(0, 0.12, 0), _put, self)
	_show()
	HotelBehindBack.whenever(self, 5.0, Vector3(0, 0.2, 0), _on_unseen)


func capture() -> Variant:
	return [int(collected), thanked]


func restore(state: Variant) -> void:
	thanked = state[1]
	collected = thanked and int(state[0]) > 0
	taken = false # Shoes left lying about find their own way home.
	_show()


func _on_unseen() -> void:
	if taken or collected or not thanked or HotelBehindBack.distance(self) < 6.0:
		return
	_waited += 1
	if _waited >= PATIENCE:
		collected = true
		_show()


func _take(player: Player) -> void:
	taken = true
	var held := Held.new(&"shoes", "Pair of shoes", Vector3(0.28, 0.12, 0.3))
	_make_pair(held)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.35, 2.6, 0)), Vector3(0.12, -0.34, -0.55))
	Hands.of(player).take(held)
	_show()


func _put(player: Player) -> void:
	var held := Hands.carried(self)
	if held == null or held.id != &"shoes":
		Captions.say(self, "Shoes were left here to be polished.")
		return
	if held.data.get("shined", false):
		thanked = true
	Hands.of(player).discard()
	taken = false
	_waited = 0
	sound("hotel_letter_land", Vector3.ZERO, -16.0, 0.7)
	_show()


func _show() -> void:
	_pair.visible = not taken and not collected
	if thanked:
		polish(_pair)
	_handle.enabled = _pair.visible
	_handle.collision_layer = Interactable.LAYER if _pair.visible else 0
	_back.enabled = taken
	_back.collision_layer = Interactable.LAYER if taken else 0
	if collected and _card == null:
		_card = Document.new()
		_card.name = "Thanks"
		_card.text = "hotel_common/shoe_thanks"
		_card.position = Vector3(0, 0.004, 0.02)
		_card.rotation.y = 0.15
		add_child(_card)


func _make_pair(parent: Node3D) -> Node3D:
	var pair := pivot(Vector3.ZERO, parent)
	for side: float in [-1.0, 1.0]:
		var shoe := (load("res://art/models/derby_shoe/derby_shoe.gltf") as PackedScene).instantiate() as Node3D
		shoe.position = Vector3(side * 0.068, 0, 0)
		shoe.rotation.y = -PI / 2.0 + side * 0.07
		shoe.scale = Vector3(1, 1, side) # One foot is the other's mirror image.
		pair.add_child(shoe)
	Blocks.light_from_probes(pair)
	return pair


## Takes the dust off, and leaves the leather dark and bright.
static func polish(pair: Node3D) -> void:
	for found: Node in pair.find_children("*", "MeshInstance3D", true, false):
		var shoe := found as MeshInstance3D
		for i: int in shoe.mesh.get_surface_count():
			var leather := shoe.mesh.surface_get_material(i).duplicate() as StandardMaterial3D
			leather.albedo_color = Color(0.42, 0.3, 0.26)
			leather.roughness_texture = null
			leather.metallic_texture = null
			leather.metallic = 0.0
			leather.roughness = 0.28
			shoe.set_surface_override_material(i, leather)
