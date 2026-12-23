extends Prop
## Table pagers in a charger. The one you take goes off sooner or later.

const WAIT := 45.0


func _ready() -> void:
	for i: int in 3:
		_puck(self).position = Vector3(0, 0.035 + i * 0.024, 0)
	handle("Take a pager", Vector3(0.2, 0.22, 0.2), Vector3(0, 0.11, 0), _give)


func _puck(parent: Node3D) -> Node3D:
	var root := pivot(Vector3.ZERO, parent)
	cylinder(0.055, 0.02, Vector3(0, 0.01, 0), "#1c1e22 r0.4", root)
	for i: int in 8:
		cylinder(0.005, 0.004, Vector3(cos(i * TAU / 8), 0, sin(i * TAU / 8)) * 0.044 + Vector3.UP * 0.021, "#701818 r0.3", root)
	return root


func _give(player: Player) -> void:
	if Hands.has(self, "pager"):
		return
	var pager := Buzzer.new(&"pager", "Pager for table 57", Vector3(0.11, 0.025, 0.11))
	_puck(pager)
	pager.pose = Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(0.16, -0.2, -0.42))
	Hands.of(player).take(pager)


class Buzzer extends Held:
	var _left := WAIT
	var _again := 0.0
	var _light: OmniLight3D

	func _ready() -> void:
		if _light == null:
			_light = OmniLight3D.new()
			_light.light_color = Color(1, 0.15, 0.1)
			_light.omni_range = 1.2
			_light.light_energy = 0.0
			_light.position.y = 0.06
			_light.light_bake_mode = Light3D.BAKE_DISABLED
			add_child(_light)

	func _process(delta: float) -> void:
		_left -= delta
		if _left > 0.0:
			return
		_again -= delta
		_light.light_energy = 1.5 if fmod(Time.get_ticks_msec() / 1000.0, 0.3) < 0.15 else 0.0
		if _again <= 0.0:
			_again = 2.5
			Sounds.play(self, "pager_buzz", Vector3.ZERO, -4.0)
			if not data.has("called"):
				data["called"] = true
				var shelves := get_tree().get_nodes_in_group(FoodCourt.SHELVES)
				if not shelves.is_empty():
					var shelf := shelves.pick_random() as Node
					var stall := FoodCourt.stall(shelf.get(&"stall"))
					shelf.call(&"order", stall.dishes[0].id, 57, 0.5)
					Captions.say(self, "Table 57 is ready at %s. You did not order anything." % String(stall.name).capitalize(), 6.0)
		if _left < -14.0:
			_left = INF
			_light.light_energy = 0.0
