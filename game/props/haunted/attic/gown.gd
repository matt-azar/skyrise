extends HauntedAtticProp
## A wedding dress on a stand. It has been turning, a little at a time, to face
## the stairs.


func _ready() -> void:
	var dress := pivot(Vector3(0, 0.06, 0))
	HauntedFinery.build("bride", dress)
	page("gown", Vector3(0.0, 1.12, 0.15), 0.0, true, dress).rotation.z = 0.06
	remark("Straighten the train", Vector3(0.7, 0.6, 0.7), Vector3(0, 0.4, 0), ["There is rice in the hem.", "It is warm, as if somebody had only now stepped out.", "It straightens itself."], "hotel_coat")
	HauntedHouse.behind_back(self, 12.0, Vector3(0, 1.1, 0), func() -> void:
		if house().is_at_peace() or not is_near():
			return
		dress.rotation.y = clampf(dress.rotation.y + randf_range(-0.35, 0.5), -0.9, 0.9))
