extends Prop
## The row of service bells. When somebody rings in one of the rooms, its bell swings.
## Each can be set swinging by hand too, which fools nobody.

const ROOMS: Array[Array] = [["dining", "SALLE"], ["bar", "BAR"], ["salon", "SALON"], ["garden", "JARDIN"], ["cloakroom", "VESTIAIRE"], ["office", "BUREAU"], ["none", "TABLE 0"]]

var _bells: Array[Node3D] = []


func _ready() -> void:
	for i: int in ROOMS.size():
		var x := -0.84 + i * 0.28
		box(Vector3(0.24, 0.06, 0.004), Vector3(x, 2.33, 0.017), RestKitchen.CREAM)
		var label := words(ROOMS[i][1], 0.034, Vector3(x, 2.33, 0.0205), Color("1d1a18"), "deco")
		label.visibility_range_end = 9.0
		var bell := pivot(Vector3(x, 2.26, 0.03))
		_bells.append(bell)
		part(RestKitchen.kept("spring_bell", func() -> Mesh:
			return RestKitchen.join([[RestKitchen.bar([Vector3(0, 0, 0), Vector3(0, 0.0, 0.05), Vector3(0, -0.03, 0.07), Vector3(0, -0.05, 0.05), Vector3(0, -0.06, 0.04)], 0.0045, RestKitchen.IRON), Vector3.ZERO],
				[RestKitchen.turned([0.05, -0.145, 0.053, -0.143, 0.034, -0.11, 0.028, -0.08, 0.012, -0.065, 0, -0.062], RestKitchen.BRASS, 18), Vector3(0, 0, 0.04)], [RestKitchen.orb(Vector3(0.018, 0.018, 0.018), RestKitchen.IRON), Vector3(0, -0.145, 0.04)]])), Vector3.ZERO, bell)
		handle("Ring " + ("table zero" if i == 6 else "the %s bell" % ["dining room", "bar", "salon", "garden", "cloakroom", "office"][i]), Vector3(0.25, 0.34, 0.16), Vector3(x, 2.2, 0.06), func(_player: Player) -> void:
			swing(i)
			if i == 6:
				Captions.say(self, "There is no table zero. It rings all the same."))
	FloorManager.when_complete(func() -> void:
		var restaurant := Personne.of(self)
		if restaurant != null:
			restaurant.news.connect(func(what: StringName, about: Dictionary) -> void:
				if what == &"bell":
					for i: int in ROOMS.size():
						if String(about.get("at", "")).begins_with(ROOMS[i][0]):
							swing(i)))
	Blocks.light_from_probes(self)


func swing(i: int) -> void:
	sound("restaurant_kitchen_spring_bell", _bells[i].position, -6.0, 0.84 + 0.06 * i)
	var shake := create_tween()
	for k: int in 9:
		shake.tween_property(_bells[i], "rotation:z", 0.4 * pow(0.75, k) * (1 if k % 2 == 0 else -1), 0.1)
	shake.tween_property(_bells[i], "rotation:z", 0.0, 0.1)
