extends Prop
## A board that says how tall a rider must be. Children have written their names at the line.


func _ready() -> void:
	words("YOU MUST BE\nTHIS TALL\nTO RIDE", 0.05, Vector3(0, 1.5, 0.017), Color("d6cbae"), "sign")
	words("44 IN.", 0.04, Vector3(0.09, 1.155, 0.018), Color("d6cbae"), "sign_light")
	var names: Array[String] = ["Leo", "Ruth", "Frank", "Dot", "Sal", "June", "Bobby", "Peg", "Al"]
	for i: int in names.size():
		var name_mark := words(names[i], 0.042, Vector3(-0.115 + (i % 3) * 0.05 + (i % 2) * 0.012, 1.09 - i * 0.021, 0.017), Color(0.78, 0.74, 0.64, 0.35 + 0.05 * i), "hand")
		name_mark.rotation.z = deg_to_rad(sin(i * 2.3) * 9.0)
