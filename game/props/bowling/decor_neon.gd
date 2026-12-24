extends BarNeon
## A small sign in bent glass that points the way to something.

## A sign in data/bowling_neon.json.
@export var sign_id := "billiards"
@export var size := Vector2(2.0, 0.62)
@export var light := Color("4fe0d8")


func _ready() -> void:
	_build_sign(sign_id, size, -1)
	lights.append(lamp(Vector3(0, size.y * 0.4, 0.5), light, 0.6, 2.6))
	_power(Vector3(0, size.y / 2.0, 0.1), 3.5)
	handle("Switch the sign", Vector3(size.x, size.y, 0.1), Vector3(0, size.y / 2.0, 0.08), _on_used)
	set_up()
	add_to_group(&"bowling_sign") # The switches behind the shoe counter.
	_wait_again()
