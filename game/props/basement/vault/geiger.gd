class_name VaultGeiger
extends Prop
## A yellow Civil Defense counter on its charging shelf. Carried about, it ticks
## now and then, and much faster near one thing (in the group "vault_hot").

const ID := &"vault_geiger"
const HOT := &"vault_hot"

var _shown: Node3D
var _handle: Interactable


func _ready() -> void:
	box(Vector3(0.34, 0.02, 0.24), Vector3(0, -0.01, 0.12), "#6d7a6c r0.5")
	_shown = pivot(Vector3(0, 0, 0.12))
	build(_shown)
	_handle = handle("Take the Geiger counter", Vector3(0.3, 0.26, 0.24), Vector3(0, 0.1, 0.12), func(player: Player) -> void:
		if Hands.has(self, ID):
			Hands.of(player).discard()
		else:
			Hands.of(player).take(held())
			Captions.say(self, "It ticks. They all tick a little.")
		sound("greenhouse_tool", Vector3.ZERO, -12.0)
		_show())
	Blocks.light_from_probes(self)


static func held() -> Held:
	var item := Held.new(ID, "Geiger counter", Vector3(0.12, 0.16, 0.22))
	item.verb = "Read"
	item.pose = Transform3D(Basis(Vector3.RIGHT, 0.35) * Basis(Vector3.UP, 0.12), Vector3(0.2, -0.3, -0.5))
	var needle := build(item)
	var works := Works.new()
	works.needle = needle
	item.add_child(works)
	item.on_use = func(player: Player) -> void:
		var rate := works.rate()
		Captions.say(player, "Off the scale. It is pointing at a chair." if rate > 20.0 else "More than there should be." if rate > 4.0 else "Ordinary. For down here." if rate > 1.4 else "Ordinary.")
	return item


func _show() -> void:
	var here := not Hands.has(self, ID)
	_shown.visible = here
	_handle.prompt = "Take the Geiger counter" if here else "Put the counter back"


func _physics_process(_delta: float) -> void:
	if Engine.get_physics_frames() % 40 == 0:
		_show()


## Returns the needle.
static func build(parent: Node3D) -> Node3D:
	for part: Array in [[Vector3(0.12, 0.1, 0.2), Vector3(0, 0.05, 0), "#e2b834 r0.4", 0.012], [Vector3(0.02, 0.03, 0.14), Vector3(0, 0.145, 0), "plastic_black", 0.005], [Vector3(0.012, 0.05, 0.012), Vector3(0, 0.12, -0.065), "plastic_black", 0.003], [Vector3(0.012, 0.05, 0.012), Vector3(0, 0.12, 0.065), "plastic_black", 0.003]]:
		var node := MeshInstance3D.new()
		node.mesh = Blocks.rounded_mesh(part[0], part[3], part[2])
		node.position = part[1]
		parent.add_child(node)
	var face := Node3D.new()
	face.position = Vector3(0, 0.1035, 0.0)
	face.rotation.x = -PI / 2.0
	parent.add_child(face)
	var dial := MeshInstance3D.new()
	dial.mesh = Blocks.box_mesh(Vector3(0.09, 0.065, 0.002), "#f2ead0 r0.4 g0.35")
	dial.position = Vector3(-0.0, 0.045, 0.0)
	face.add_child(dial)
	for i: int in 7:
		var mark := MeshInstance3D.new()
		mark.mesh = Blocks.box_mesh(Vector3(0.0015, 0.008, 0.001), "#a02c28 r0.5" if i > 4 else "#1c1a18 r0.5")
		var angle := lerpf(0.9, -0.9, i / 6.0)
		mark.position = Vector3(-sin(angle) * 0.045, 0.022 + cos(angle) * 0.045, 0.0015)
		mark.rotation.z = angle
		face.add_child(mark)
	var needle := Node3D.new()
	needle.position = Vector3(0, 0.022, 0.002)
	needle.rotation.z = 0.9
	face.add_child(needle)
	var hand := MeshInstance3D.new()
	hand.mesh = Blocks.box_mesh(Vector3(0.0018, 0.042, 0.001), "#1c1a18 r0.4")
	hand.position.y = 0.02
	needle.add_child(hand)
	return needle


## Clicks at random, more often near the hot thing.
class Works extends Node3D:
	var needle: Node3D
	var _wait := 0.5
	var _shown := 0.0

	func rate() -> float:
		var nearest := INF
		for node: Node in get_tree().get_nodes_in_group(HOT):
			nearest = minf(nearest, (node as Node3D).global_position.distance_to(global_position))
		return 0.7 + 42.0 / (1.0 + nearest * nearest * 1.1)

	func _process(delta: float) -> void:
		var now := rate()
		_shown = lerpf(_shown, clampf(log(now / 0.7) / log(45.0), 0.0, 1.0), 1.0 - exp(-3.0 * delta))
		needle.rotation.z = lerpf(0.9, -0.9, _shown) + randf_range(-0.03, 0.03)
		_wait -= delta
		if _wait <= 0.0:
			_wait = -log(maxf(randf(), 0.0001)) / now
			Sounds.play(self, "vault_click", Vector3.ZERO, -7.0, randf_range(0.95, 1.05))
