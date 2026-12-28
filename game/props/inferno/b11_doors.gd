class_name InfernoDoors
extends Prop
## The shut doors of B11. Whoever knocks at one is answered from inside, once.

const ANSWER := 2.6 ## Seconds until then.
## Where they are, x and z, and which way they face, in degrees. The origin is the elevator's.
const SHUT: Array[Vector3] = [Vector3(-13.3, 8.5, 90), Vector3(13.3, 13.3, -90), Vector3(-5.36, 25.5, 180), Vector3(5.36, 25.5, 180), Vector3(-5.99, 1.4, 0), Vector3(5.99, 1.4, 0)]

var answered: Array[int] = []


func _ready() -> void:
	remember()
	for i: int in SHUT.size():
		var turn := Basis(Vector3.UP, deg_to_rad(SHUT[i].z))
		var made := handle("Knock", Vector3(1.6, 1.5, 0.12), Vector3(SHUT[i].x, 1.45, SHUT[i].y) + turn * Vector3(0, 0, 0.02), func(_player: Player) -> void: _knock(i))
		made.rotation.y = deg_to_rad(SHUT[i].z)


func _knock(door: int) -> void:
	var turn := Basis(Vector3.UP, deg_to_rad(SHUT[door].z))
	var at := Vector3(SHUT[door].x, 1.4, SHUT[door].y) + turn * Vector3(0, 0, 0.1)
	sound("inferno_b11_knock", at, -8.0)
	if door in answered:
		return
	answered.append(door)
	get_tree().create_timer(ANSWER, false).timeout.connect(func() -> void: sound("inferno_b11_answer", at, -7.0))


func capture() -> Dictionary:
	return {"answered": answered}


func restore(state: Dictionary) -> void:
	answered.assign(state.get("answered", []))
