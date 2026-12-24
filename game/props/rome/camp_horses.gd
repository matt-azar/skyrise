class_name RomeCampHorses
extends Prop
## The picket line is behind this cloth. The horses can be heard, smelled and fed.

const HAY := &"rome_hay"

var fed := 0

var _wait := 6.0


func _ready() -> void:
	handle("Take some hay", Vector3(0.72, 0.4, 0.46), Vector3(0.72, 0.2, 0.42), _take)
	handle("Listen at the cloth", Vector3(2.4, 1.0, 0.24), Vector3(0, 1.3, 0.05), _use)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = randf_range(9.0, 22.0)
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player != null and player.global_position.distance_to(global_position) < 12.0:
		sound(["rome_camp_snort", "rome_camp_stamp", "rome_camp_munch"].pick_random(), Vector3(randf_range(-1.0, 1.0), 1.0, -0.8), -8.0, randf_range(0.92, 1.05))


func _take(player: Player) -> void:
	var held := Held.new(HAY, "Handful of hay", Vector3(0.24, 0.06, 0.12))
	held.verb = ""
	var parts: Array = []
	for i: int in 16:
		parts.append([Blocks.box_mesh(Vector3(0.26, 0.004, 0.004), "#a08548 r1"), RomeCampKit.put(Vector3(randf_range(-0.03, 0.03), 0.02 + randf() * 0.03, randf_range(-0.03, 0.03)), Vector3(randf_range(-9, 9), randf_range(-22, 22), randf_range(-9, 9)))])
	var bunch := MeshInstance3D.new()
	bunch.mesh = RomeCampKit.merge(parts)
	held.add_child(bunch)
	Hands.of(player).take(held)
	sound("rome_camp_leather", Vector3(0.7, 0.3, 0.4), -10.0, 1.4)


func _use(player: Player) -> void:
	if Hands.has(self, String(HAY)):
		Hands.of(player).discard()
		fed += 1
		sound("rome_camp_munch", Vector3(0, 1.6, -0.3), -2.0)
		_nicker()
		Captions.say(self, ["Something large takes it out of your hand, very politely.", "Two of them want it. There is a discussion.", "Nobody back there is worried about Philippi."][(fed - 1) % 3])
		return
	sound("rome_camp_stamp", Vector3(0.4, 0.2, -0.6), -3.0)
	_wait = 1.4
	Captions.say(self, "Horses, a good many. They have heard you too.")


func _nicker() -> void:
	await get_tree().create_timer(2.8, false).timeout
	sound("rome_camp_nicker", Vector3(-0.2, 1.4, -0.7), -5.0)
