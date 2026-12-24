extends Prop
## The switch for the lamps under water, and pilot lights that tell what the pump room does.

var _rocker: MeshInstance3D
var _pilots: Dictionary[String, MeshInstance3D] = {}
var _thermometer: Label3D


func _ready() -> void:
	words("POOL LAMPS", 0.032, Vector3(-0.1, 0.29, 0.033), Color("1c2b4a"), "round")
	box(Vector3(0.12, 0.16, 0.012), Vector3(-0.1, 0.17, 0.034), GymClub.INK)
	_rocker = rounded(Vector3(0.085, 0.12, 0.03), 0.008, Vector3(-0.1, 0.17, 0.045), GymClub.WHITE)
	handle("Pool lamps", Vector3(0.18, 0.24, 0.1), Vector3(-0.1, 0.18, 0.06), _on_lamps)
	for row: Array in [["WAVES", "waves", 0.255], ["PUMP", "pump", 0.205], ["AIR", "air", 0.155]]:
		words(row[0], 0.026, Vector3(0.13, row[2], 0.033), Color("1c2b4a"), "round")
		_pilots[row[1]] = ball(0.012, Vector3(0.05, row[2], 0.034), "#4a2a1a r0.3")
	_thermometer = words("82°", 0.07, Vector3(0.105, 0.075, 0.033), Color("1f57b8"), "bold")
	GymPool.hear(self, _show.unbind(1))
	_show()


func _show() -> void:
	var pool := GymPool.of(self)
	if pool == null:
		return
	_rocker.rotation.x = -0.16 if pool.settings.lamps else 0.16
	for id: String in _pilots:
		var on: bool = float(pool.settings[id]) > 0.0 if pool.settings[id] is float else bool(pool.settings[id])
		_pilots[id].mesh.surface_set_material(0, Blocks.material("#ffb23e r0.3 g3" if on else "#4a2a1a r0.3"))
	_thermometer.text = "%d°" % roundi(pool.settings.heat)


func _on_lamps(_player: Player) -> void:
	var pool := GymPool.of(self)
	pool.put(&"lamps", not pool.settings.lamps)
	sound("gym_pool_thunk", Vector3(-0.1, 0.17, 0), -4.0)
