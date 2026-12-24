extends GymCourt
## The painted floor. The lettering in the center circle stands in for the badge.


func _ready() -> void:
	super()
	var name_of := words("LAPWING", 0.4, Vector3(0, 0.012, 0.0), Color("f1ece0"), "round")
	name_of.name = "BadgeName"
	name_of.rotation = Vector3(-PI / 2.0, -PI / 2.0, 0)
	for side: float in [-1.0, 1.0]:
		var line := words(["ATHLETIC CLUB", "1974"][0 if side < 0 else 1], 0.17, Vector3(side * -0.42, 0.012, 0), Color("f2b632"), "round")
		line.rotation = name_of.rotation
