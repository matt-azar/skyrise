class_name FreightCrowbar
extends Prop
## A crowbar on two nails. It comes back when it was left somewhere.

const ID := &"freight_crowbar"

var _shown: Node3D
var _handle: Interactable


func _ready() -> void:
	collision_layer = 0
	for x: float in [-0.12, 0.12]:
		cylinder(0.004, 0.06, Vector3(x, -0.015, 0.03), "metal").rotation.x = PI / 2.0
	_shown = _bar()
	_shown.rotation.z = PI / 2.0
	_shown.position = Vector3(0, 0, 0.04)
	add_child(_shown)
	_handle = handle("Take the crowbar", Vector3(0.62, 0.2, 0.16), Vector3(0, 0, 0.06), func(player: Player) -> void:
		var hands := Hands.of(player)
		if Hands.has(self, ID):
			hands.discard()
			_show(true)
		elif _shown.visible:
			hands.take(held())
			_show(false)
		sound("freight_iron", Vector3.ZERO, -8.0))


static func _bar() -> Node3D:
	return (load("res://art/models/crowbar_01/crowbar_01.gltf") as PackedScene).instantiate() as Node3D


static func held() -> Held:
	var item := Held.new(ID, "Crowbar", Vector3(0.6, 0.05, 0.09))
	var bar := _bar()
	bar.rotation = Vector3(-PI / 2.0, 0, PI / 2.0)
	bar.position.y = 0.03
	item.add_child(bar)
	item.pose = Transform3D(Basis.from_euler(Vector3(0.3, 1.1, 0.5)), Vector3(0.26, -0.3, -0.5))
	item.mass = 2.0
	return item


func _show(here: bool) -> void:
	_shown.visible = here
	_handle.prompt = "Take the crowbar" if here else "Hang up the crowbar"


func _physics_process(_delta: float) -> void:
	if not _shown.visible and Engine.get_physics_frames() % 60 == 0 and not Hands.has(self, ID):
		_show(true)
