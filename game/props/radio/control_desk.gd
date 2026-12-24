extends Prop
## The broadcast desk's name, on the side the visitors see.


func _ready() -> void:
	words("HALFLIGHT", 0.17, Vector3(0, 0.44, -0.462), Color("#e8dcc0"), "round").rotation.y = PI
	words("108.3  just past the end of the dial", 0.05, Vector3(0, 0.315, -0.462), Color("#ffb04a"), "sign").rotation.y = PI
