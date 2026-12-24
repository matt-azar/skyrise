extends Prop
## The board that shows how the water goes round.


func _ready() -> void:
	var ink := Color("1c2b4a")
	for label: Array in [["HOW THE WATER GOES ROUND", 0.075, 0.0, 1.2], ["PUMPS", 0.05, 0.76, 0.12], ["SAND", 0.05, 0.29, 0.1], ["BOILER", 0.05, -0.34, 0.1],
			["3.6 M", 0.06, -0.85, 0.72], ["1.2 M", 0.06, 0.35, 1.02], ["BACK TO THE POOL, WARM", 0.034, -0.83, 0.165]]:
		words(label[0], label[1], Vector3(label[2], label[3], 0.0385), ink, "round")
