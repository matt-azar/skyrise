extends Prop
## A voting paddle left on a seat. It can be picked up, turned over and waved.

@export var front := "UP"
@export var back := "DOWN"


func _ready() -> void:
	var paddle := pivot(Vector3.ZERO)
	_build(paddle)
	paddle.rotation = Vector3(-PI / 2.0, 0.3, 0)
	Blocks.light_from_probes(self)
	var take := handle("Take the paddle", Vector3(0.24, 0.06, 0.4), Vector3(0, 0.02, -0.1), func(player: Player) -> void:
		Hands.of(player).take(_held())
		paddle.hide())
	take.used.connect(func(_player: Player) -> void: take.queue_free())


func _build(parent: Node3D) -> void:
	cylinder(0.11, 0.008, Vector3(0, 0.21, 0), "#e2d8c2 r0.3", parent).rotation.x = PI / 2.0
	var rim: Array[Vector2] = [Vector2(0.108, -0.007), Vector2(0.116, -0.007), Vector2(0.116, 0.007), Vector2(0.108, 0.007)]
	lathe(rim, Vector3(0, 0.21, 0), "#c9652a r0.6", parent).rotation.x = PI / 2.0
	rounded(Vector3(0.026, 0.14, 0.014), 0.006, Vector3(0, 0.04, 0), "wood", parent)
	for side: float in [1.0, -1.0]:
		var text := front if side > 0.0 else back
		var label := words(text, 0.1 if text.length() < 4 else 0.066, Vector3(0, 0.21, side * 0.006), QuizSet.NAVY, "bold", parent)
		label.rotation.y = 0.0 if side > 0.0 else PI


func _held() -> Held:
	var held := Held.new(&"tv_paddle", "Paddle", Vector3(0.22, 0.02, 0.32))
	var turned := pivot(Vector3.ZERO, held)
	_build(turned)
	held.pose = Transform3D(Basis(Vector3.UP, PI), Vector3(0.17, -0.27, -0.48))
	held.verb = "Turn it over"
	held.on_use = func(by: Player) -> void:
		Sounds.play(by.camera, "page", Vector3(0, -0.2, -0.4), -12.0, 0.8)
		held.create_tween().tween_property(turned, "rotation:y", turned.rotation.y + PI, 0.3).set_trans(Tween.TRANS_BACK)
	return held
