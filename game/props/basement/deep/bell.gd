class_name DeepBell
extends Prop
## A bell hung under the water, for signals to the divers who cleaned the cistern.
## The chain is on the island. Things below notice it. The origin is on the island.

var rung := 0
var _chain: Node3D
var _light: OmniLight3D
var _busy := false


func _ready() -> void:
	remember()
	var iron := "#1c1f20 r0.55 m0.6"
	tube([Vector3(0, 0, 0), Vector3(0, 2.1, 0), Vector3(0.1, 2.28, 0), Vector3(0.75, 2.35, 0)] as Array[Vector3], 0.035, iron)
	tube([Vector3(0, 1.6, 0), Vector3(0.45, 2.3, 0)] as Array[Vector3], 0.02, iron)
	Blocks.add_shape(self, "Post", Vector3(0.14, 2.2, 0.14), Vector3(0, 1.1, 0))
	_chain = pivot(Vector3(0.7, 2.33, 0))
	for i: int in 24:
		box(Vector3(0.012 if i % 2 else 0.032, 0.07, 0.032 if i % 2 else 0.012), Vector3(0, -0.04 - i * 0.062, 0), "#54493c r0.5 m0.7", _chain)
	tube([Vector3(0, -1.5, 0), Vector3(0, -4.4, 0)] as Array[Vector3], 0.012, "#54493c r0.6 m0.6", _chain)
	ball(0.06, Vector3(0, -1.15, 0), "#8a7547 r0.36 m0.75", _chain)
	lathe([Vector2(0.16, 0.5), Vector2(0.2, 0.25), Vector2(0.34, 0), Vector2(0.38, 0), Vector2(0.36, 0.02), Vector2(0.24, 0.25), Vector2(0.2, 0.55), Vector2(0.06, 0.62)] as Array[Vector2], Vector3(0.7, -2.7, 0), "greenhouse_copper")
	_light = lamp(Vector3(0.7, -2.6, 0), Color("8fc8b4"), 0.0, 7.0)
	_light.visible = false
	handle("Ring the bell under the water", Vector3(0.36, 1.3, 0.36), Vector3(0.7, 1.35, 0), _on_used)


func _on_used(_player: Player) -> void:
	if _busy:
		return
	_busy = true
	rung += 1
	fact("deep_bell")
	var waters := DeepWaters.of(self)
	waters.note("bell", rung)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_chain, ^"position:y", 2.2, 0.25)
	sound("deep_bell_under", Vector3(0.7, -1.5, 0), 0.0)
	_light.visible = true
	var glow := create_tween()
	glow.tween_property(_light, ^"light_energy", 2.6, 0.3)
	glow.tween_property(_light, ^"light_energy", 0.0, 6.0)
	for i: int in 5:
		waters.ripple(Vector2(global_position.x + 0.7, global_position.z), 1.6)
		var tween := create_tween()
		tween.tween_interval(0.7)
		await tween.finished
		if not is_inside_tree():
			return
		if i == 0:
			create_tween().tween_property(_chain, ^"position:y", 2.33, 0.6)
	var thing := get_parent().get_node_or_null(^"Thing") as DeepThing
	if thing != null:
		thing.pass_by()
	if rung == 1:
		Captions.say(self, "Ripples come back from the far wall. There are too many of them.")
	_busy = false
	_light.visible = _light.light_energy > 0.01


func capture() -> Dictionary:
	return {"rung": rung}


func restore(state: Dictionary) -> void:
	rung = int(state.rung)
