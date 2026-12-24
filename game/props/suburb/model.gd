class_name SuburbModel
extends Prop
## The street, a thirtieth of its size. Its windows are lit when the real ones
## are, a push on a roof turns on one of that house's lamps, and there is a
## little figure in red that stands where the player stands.

const SCALE := 0.045
const HOUSES: Dictionary[String, Array] = { ## Middle, size and lamps of each house.
	"4": [Vector2(0.0, -0.9), Vector2(14.4, 7.5), "#a9c0d9", ["porch_4"]],
	"6": [Vector2(-15.2, 8.5), Vector2(8.4, 9.8), "#f0dfa8", ["w_living", "w_dining", "w_bed_front", "w_up_hall", "w_bed_side"]],
	"8": [Vector2(15.2, 8.5), Vector2(8.4, 9.8), "#a3cdb4", ["e_living", "e_dining", "e_bed_front", "e_up_hall", "e_bed_side"]],
	"10": [Vector2(1.5, -11.6), Vector2(9.8, 1.0), "#e8b8b4", ["porch_10"]],
}

var _panes: Dictionary[String, StandardMaterial3D] = {}
var _figure: Node3D
var _since := 0.0
var _walls: Dictionary[String, MeshInstance3D] = {}


func _ready() -> void:
	const TOP := 0.8
	rounded(Vector3(1.96, 0.05, 1.5), 0.01, Vector3(0, TOP - 0.03, 0), "wood")
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			box(Vector3(0.06, TOP - 0.05, 0.06), Vector3(x * 0.92, (TOP - 0.05) / 2, z * 0.68), "wood")
	box(Vector3(1.86, 0.012, 1.4), Vector3(0, TOP, 0), "#6aa84a r0.95")
	cylinder(3.5 * SCALE, 0.004, _at(Vector2(-0.4, 7.9), 0.006), "#4a4c50 r0.9")
	box(Vector3(4.4 * SCALE, 0.004, 6 * SCALE), _at(Vector2(0.3, 12.2), 0.006), "#4a4c50 r0.9")
	box(Vector3(3.0 * SCALE, 0.004, 5 * SCALE), _at(Vector2(-4.6, 4.0), 0.0065), "#b9b6ae r0.9")
	Blocks.add_shape(self, "Shape", Vector3(1.96, TOP, 1.5), Vector3(0, TOP / 2, 0))
	for id: String in HOUSES:
		var house := HOUSES[id]
		var size := Vector2(house[1]) * SCALE
		var tall := 5.5 * SCALE
		var walls := box(Vector3(size.x, tall, size.y), _at(house[0], tall / 2 + 0.005), String(house[2]) + " r0.7")
		_walls[id] = walls
		var across := id in ["6", "8"]
		var span := size.x if across else size.y
		var roof := part(Shapes.prism(PackedVector2Array([Vector2(-span / 2 - 0.02, 0), Vector2(span / 2 + 0.02, 0), Vector2(0, 0.075)]), (size.y if across else size.x) + 0.03, Blocks.material("#6d6a72 r0.9")), _at(house[0], tall + 0.005))
		roof.rotation.y = 0.0 if across else PI / 2.0
		roof.visibility_range_end = 0.0
		var lamps: Array = house[3]
		for i: int in lamps.size():
			var pane := StandardMaterial3D.new()
			pane.albedo_color = Color("#39424e")
			pane.emission_enabled = true
			pane.emission = Color("#ffc070")
			_panes[String(lamps[i])] = pane
			var side := 1.0 if id == "6" else -1.0
			var made: MeshInstance3D
			if across:
				var z := [5.5, 11.5, 5.5, 8.5, 11.5][i] as float
				made = box(Vector3(0.003, 1.35 * SCALE, 1.2 * SCALE), _at(Vector2(side * -10.98, z if side > 0 else 17 - z), (1.4 if i < 2 else 4.35) * SCALE), "light_panel")
			else:
				made = box(Vector3(1.0 * SCALE, 1.6 * SCALE, 0.003), _at(Vector2(house[0]) + Vector2(1.2, Vector2(house[1]).y / 2 + 0.05), 1.2 * SCALE), "light_panel")
			made.material_override = pane
		handle("Tap No. %s" % id, Vector3(size.x, tall + 0.08, size.y), _at(house[0], tall / 2 + 0.04), func(_player: Player) -> void: tap(id)).name = "House" + id
	for spot: Vector2 in [Vector2(-7.6, 5), Vector2(-7.6, 11.8), Vector2(7.6, 12), Vector2(7.6, 5.2)]:
		ball(0.05, _at(spot, 0.13), "#4f8a3c r0.95")
		tube([_at(spot, 0.0), _at(spot, 0.1)], 0.006, "#6a4e36 r0.9")
	_figure = pivot(Vector3.ZERO)
	lathe([Vector2(0.014, 0), Vector2(0.007, 0.045), Vector2(0.0, 0.05)], Vector3.ZERO, "#c8322a r0.4", _figure)
	ball(0.009, Vector3(0, 0.056, 0), "#c8322a r0.4", _figure)
	SuburbTown.of(self).lamp_turned.connect(func(_id: String, _on: bool) -> void: _show())
	_show()


## Turns the next lamp in a house on, or all of them off when all are lit.
func tap(id: String) -> void:
	var town := SuburbTown.of(self)
	sound("click", _at(HOUSES[id][0], 0.2), -8.0, 1.2)
	var lamps: Array = HOUSES[id][3]
	for lamp_id: String in lamps:
		if not town.is_lit(lamp_id):
			town.turn_lamp(lamp_id, true)
			return
	for lamp_id: String in lamps:
		town.turn_lamp(lamp_id, false)


func figure_at() -> Vector2:
	return Vector2(_figure.position.x, _figure.position.z) / SCALE + Vector2(0, 0)


func _process(delta: float) -> void:
	_since += delta
	if _since < 0.15:
		return
	_since = 0.0
	var town := SuburbTown.of(self)
	var who := town.player()
	if who == null or town.distance_to_player(self) > 9.0:
		return
	var local := (get_parent() as Node3D).to_local(who.global_position)
	_figure.position = _at(Vector2(local.x, local.z), 0.006)
	# Indoors it is up on the roof, where it can be seen.
	for id: String in HOUSES:
		var away := (Vector2(local.x, local.z) - Vector2(HOUSES[id][0])).abs()
		if away.x < Vector2(HOUSES[id][1]).x / 2 and away.y < Vector2(HOUSES[id][1]).y / 2:
			_figure.position.y += 5.5 * SCALE + 0.045


func _at(plan: Vector2, high: float) -> Vector3:
	return Vector3(plan.x * SCALE, 0.806 + high, plan.y * SCALE)


func _show() -> void:
	for id: String in _panes:
		_panes[id].emission_energy_multiplier = 1.8 if SuburbTown.of(self).is_lit(id) else 0.0
