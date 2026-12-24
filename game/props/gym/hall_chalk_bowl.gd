extends Prop
## A bowl of chalk on a stand. Chalked hands hold on longer for a few minutes,
## and a clap sends up a cloud.

var _dusted: GymHallRig


func _ready() -> void:
	_dusted = GymHallRig.new() # Only for its puffs.
	add_child(_dusted)
	_dusted.set_process(false)
	ball(0.2, Vector3(0, 0.86, 0), "#f6f4ee r1.0").scale = Vector3(1, 0.22, 1)
	for i: int in 3:
		rounded(Vector3(0.07, 0.045, 0.05), 0.008, Vector3(-0.07 + i * 0.075, 0.9, 0.03 * (i - 1)), "#fbf9f4 r1.0").rotation = Vector3(0.2 * i, i * 0.9, 0.15)
	handle("Chalk your hands", Vector3(0.56, 0.3, 0.56), Vector3(0, 0.9, 0), _chalk)


func _chalk(player: Player) -> void:
	var first := Time.get_ticks_msec() >= GymHallRig.chalked_until
	GymHallRig.chalk()
	sound("gym_hall_chalk", Vector3(0, 0.9, 0), -4.0, randf_range(0.93, 1.07))
	_dusted.puff(Vector3(0, 0.95, 0), 10)
	fact("gym_chalk")
	await get_tree().create_timer(0.55).timeout
	if not is_instance_valid(player):
		return
	var hands := to_local(player.camera.global_position - player.camera.global_basis.z * 0.55 - Vector3.UP * 0.12)
	sound("gym_hall_clap", hands, -4.0, randf_range(0.95, 1.08))
	_dusted.puff(hands, 22)
	if first:
		player.hint_changed.emit("Chalked hands tire more slowly")
