extends Prop
## The sign over the desk.


func _ready() -> void:
	for back: float in [0.0, PI]:
		var letters := words("OPEN TO WHOEVER IS AWAKE", 0.175, Vector3(0, 1.335, 0.031).rotated(Vector3.UP, back), Color("e0bd70"), "serif_bold")
		letters.rotation.y = back
		letters.shaded = true
