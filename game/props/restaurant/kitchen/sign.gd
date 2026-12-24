extends Prop
## Gilt words on a pane of green glass over a door, with a gas jet behind. Below it, a
## waiter's conscience: it has something to say to whoever carries a plate through.

@export var text := "SORTIE"

var lit := true

var _pane: MeshInstance3D
var _use: Interactable
var _inside := false


func _ready() -> void:
	remember()
	part(RestKitchen.kept("sign_frame", func() -> Mesh:
		var parts: Array = [[RestKitchen.block(Vector3(0.86, 0.03, 0.06), RestKitchen.BRASS, 0.01), Vector3(0, 0.135, 0.03)], [RestKitchen.block(Vector3(0.86, 0.03, 0.06), RestKitchen.BRASS, 0.01), Vector3(0, -0.135, 0.03)], [RestKitchen.block(Vector3(0.03, 0.27, 0.06), RestKitchen.BRASS, 0.01), Vector3(-0.42, 0, 0.03)], [RestKitchen.block(Vector3(0.03, 0.27, 0.06), RestKitchen.BRASS, 0.01), Vector3(0.42, 0, 0.03)]]
		for i: int in 2:
			var side := 1.0 - 2.0 * i
			parts.append([RestKitchen.bar([Vector3(side * 0.42, 0.13, 0.03), Vector3(side * 0.47, 0.19, 0.03), Vector3(side * 0.36, 0.23, 0.03), Vector3(side * 0.16, 0.18, 0.03), Vector3(0, 0.21, 0.03)], 0.009, RestKitchen.BRASS), Vector3.ZERO])
		for k: int in 3:
			parts.append([RestKitchen.block(Vector3(0.016, 0.07, 0.012), RestKitchen.BRASS, 0.004), RestKitchen.turn(Vector3(0, 0, -22 * (k - 1)), Vector3(0.018 * (k - 1), 0.2, 0.04))])
		return RestKitchen.join(parts)), Vector3.ZERO)
	_pane = box(Vector3(0.82, 0.25, 0.012), Vector3(0, 0, 0.035), "#14565c r0.1")
	words(text, 0.17, Vector3(0, -0.002, 0.044), Color("f0cf7c"), "deco")
	_use = handle("", Vector3(0.86, 0.3, 0.12), Vector3(0, 0, 0.05), func(_player: Player) -> void:
		sound("click", Vector3.ZERO, -12.0)
		_show(not lit))
	Blocks.light_from_probes(self)
	RestKitchen.rest_when_far(self, 5.0)
	_show(true)


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	_show(bool(state))


func _show(now: bool) -> void:
	lit = now
	_pane.material_override = Blocks.material("#1d7a7c r0.2 g0.55" if now else "#123c40 r0.1")
	_use.prompt = "Turn down the sign" if now else "Light the sign"


func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var at := to_local(player.global_position)
	var near := absf(at.x) < 0.6 and at.z > 0.0 and at.z < 0.8
	if near and not _inside:
		var held := Hands.carried(self)
		if held != null and String(held.id).begins_with("dish:"):
			Captions.say(self, "With the shoulder. Never with the plate.")
	_inside = near
