extends Prop
## Turns lamps of the lounge on and off: those within `reach` of the switch whose kind is in `kinds`.

@export var reach := 30.0
## Scene names, such as "bowling_sputnik_lamp". Empty means every lamp.
@export var kinds := ""

var _lever: Node3D


func _ready() -> void:
	_lever = pivot(Vector3(0, 0, 0.008))
	rounded(Vector3(0.012, 0.03, 0.014), 0.004, Vector3(0, 0.006, 0.004), "#efe2c6 r0.4", _lever)
	handle("Switch the lights", Vector3(0.12, 0.16, 0.05), Vector3(0, 0, 0.02), func(_player: Player) -> void:
		var lamps := _lamps()
		var now := not lamps.any(func(light: Node) -> bool: return light.get(&"on"))
		sound("click", Vector3.ZERO, -8.0, 0.9)
		_lever.rotation.x = 0.0 if now else 0.6
		for light: Node in lamps:
			light.call(&"switch", now))


func _lamps() -> Array[Node]:
	return get_tree().get_nodes_in_group(BarLight.GROUP).filter(func(light: Node) -> bool:
		return (light as Node3D).global_position.distance_to(global_position) < reach \
				and (kinds.is_empty() or light.scene_file_path.get_file().get_basename() in kinds.split(",")))
