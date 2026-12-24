extends Prop
## A folding seat under a window of the running track. It opens for whoever sits
## and folds flat again behind them, so the lane stays clear.

const TOP := Vector3(0, 0.47, 0.19)

var _flap: Node3D
var _seat: Seat


func _ready() -> void:
	_flap = pivot(Vector3(0, 0.43, 0.035))
	var pad := BowlingAssembly.new()
	pad.rounded(Vector3(0.44, 0.045, 0.34), 0.02, Vector3(0, 0.02, 0.17), "#f2b632 r0.38")
	pad.box(Vector3(0.4, 0.012, 0.3), Vector3(0, -0.008, 0.16), "#cfd2d6 r0.26 m0.5")
	part(pad.build(), Vector3.ZERO, _flap)
	_flap.rotation.x = -PI / 2.0
	_seat = Seat.new()
	_seat.prompt = "Fold down the seat and sit"
	_seat.position = TOP
	_seat.size = Vector3(0.5, 0.95, 0.24)
	add_child(_seat)
	_seat.used.connect(func(_player: Player) -> void:
		sound("gym_training_flip", TOP, -8.0)
		create_tween().tween_property(_flap, "rotation:x", 0.0, 0.2)
		set_process(true))
	set_process(false)


func _process(_delta: float) -> void:
	if _seat.sitter == null:
		set_process(false)
		sound("gym_training_flip", TOP, -5.0, 0.9)
		create_tween().tween_property(_flap, "rotation:x", -PI / 2.0, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
