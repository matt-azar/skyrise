class_name LullFrontBroom
extends Prop
## A broom on a hook. It can be taken down and pushed about. The dust does not mind.
## The origin is on the floor, by the wall, and it faces +Z.

var swept := 0

var _broom: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_broom = pivot(Vector3(0, 0.02, 0.06))
	_broom.rotation.z = 0.06
	_make(_broom)
	_handle = handle("Take the broom", Vector3(0.3, 1.5, 0.14), Vector3(0, 0.75, 0.06), func(player: Player) -> void:
		if _broom.visible:
			Hands.of(player).take(_held())
			_broom.hide()
		elif Hands.has(self, "jazz_broom"):
			Hands.of(player).discard()
			_broom.show()
		else:
			Captions.say(self, "A clean outline of a broom.")
		_handle.prompt = "Take the broom" if _broom.visible else "Put back the broom")


func _make(root: Node3D) -> void:
	cylinder(0.012, 1.15, Vector3(0, 0.85, 0), "#a98452 r0.7", root)
	part(Shapes.prism(PackedVector2Array([Vector2(-0.17, 0), Vector2(0.17, 0), Vector2(0.12, 0.22), Vector2(0.03, 0.3), Vector2(-0.03, 0.3), Vector2(-0.12, 0.22)]), 0.045, Blocks.material("#c9a45a r1")), Vector3.ZERO, root)
	for y: float in [0.17, 0.21]:
		box(Vector3(0.27 - (y - 0.17), 0.006, 0.05), Vector3(0, y, 0), "#8c2c2a r0.8", root)
	LullFront.merge(root)


func _held() -> Held:
	var held := Held.new(&"jazz_broom", "Broom", Vector3(0.34, 0.05, 1.4))
	var body := pivot(Vector3.ZERO, held)
	_make(body)
	held.verb = "Sweep"
	held.mass = 0.6
	var rest := Transform3D(Basis.from_euler(Vector3(0.35, 0.2, -0.12)), Vector3(0.24, -1.5, -0.75))
	held.pose = rest
	held.on_use = func(player: Player) -> void:
		swept += 1
		Sounds.play(player, "jazz_front_sweep", Vector3(0, 0.1, -0.6), -7.0, randf_range(0.92, 1.05))
		var tween := body.create_tween().set_trans(Tween.TRANS_SINE)
		for x: float in [0.28, -0.3, 0.0]:
			tween.tween_property(body, "position:x", x, 0.26)
		LullFront.puff(self, to_local(player.global_position - player.camera.global_basis.z * Vector3(1, 0, 1) * 0.9 + Vector3.UP * 0.08))
		if swept % 6 == 5:
			Captions.say(player, "It is the same dust. It has moved to the left.")
	return held


func capture() -> int:
	return swept


func restore(state: Variant) -> void:
	swept = int(state)
