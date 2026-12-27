extends HauntedAtticProp
## A wedding dress on a stand. Now and then it has turned a little.


func _ready() -> void:
	var dress := pivot(Vector3(0, 0.06, 0))
	MadeModel.add(dress, "res://art/models/evening_gowns/evening_gowns.glb", "mourning_ivory", Vector3(0, -0.04, 0))
	page("gown", Vector3(0.0, 1.12, 0.15), 0.0, true, dress).rotation.z = 0.06
	remark("Straighten the train", Vector3(0.7, 0.6, 0.7), Vector3(0, 0.4, 0), ["There is rice in the hem."], "hotel_coat")
	HauntedHouse.behind_back(self, 300.0, Vector3(0, 1.1, 0), func() -> void:
		if house().is_at_peace() or not is_near():
			return
		dress.rotation.y = clampf(dress.rotation.y + randf_range(-0.2, 0.2), -0.5, 0.5))
