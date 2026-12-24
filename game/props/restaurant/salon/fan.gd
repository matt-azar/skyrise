extends Prop
## An ivory fan on a stand. In the hand it opens, stirs the air and puts out candles.

const IVORY := "#efe4c8 r0.4"
const LEAF := "#1f6468 r0.6"
const REACH := 2.4

var taken := false

var _rest: Node3D
var _touch: Interactable
var _held: Held


func _ready() -> void:
	remember()
	_rest = pivot(Vector3(0, 0.05, 0))
	draw(_rest, 1.0)
	_rest.rotation.x = -0.18
	lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.048, 0.006), Vector2(0.015, 0.014), Vector2(0.008, 0.045), Vector2(0, 0.05)], Vector3.ZERO, "#b08a45 r0.34 m0.85")
	_touch = handle("Take the ivory fan", Vector3(0.34, 0.24, 0.1), Vector3(0, 0.15, 0), _on_used)
	_show()


## The fan upright, its pivot at the origin. `spread` runs from 0, shut, to 1.
static func draw(root: Node3D, spread: float) -> void:
	for old: Node in root.get_children():
		old.free()
	for i: int in 15:
		var turn := (i - 7) / 7.0 * 1.15 * maxf(spread, 0.03)
		var rib := MeshInstance3D.new()
		rib.mesh = Shapes.prism(PackedVector2Array([Vector2(-0.003, -0.012), Vector2(0.003, -0.012), Vector2(0.0055, 0.11), Vector2(0.0035, 0.185), Vector2(-0.0035, 0.185), Vector2(-0.0055, 0.11)]), 0.0016, Blocks.material(IVORY))
		rib.rotation.z = -turn
		rib.position.z = i * 0.0007
		root.add_child(rib)
		if i < 14 and spread > 0.2: # A pleat of painted silk between two ribs.
			var next := (i - 6) / 7.0 * 1.15 * spread
			var leaf := PackedVector2Array()
			for corner: Array in [[turn, 0.09], [turn, 0.182], [next, 0.182], [next, 0.09]]:
				leaf.append(Vector2(sin(float(corner[0])), cos(float(corner[0]))) * float(corner[1]))
			var silk := MeshInstance3D.new()
			silk.mesh = Shapes.prism(leaf, 0.0008, Blocks.material(LEAF if i % 2 == 0 else "#2a7478 r0.6"))
			silk.position.z = i * 0.0007 - 0.001
			root.add_child(silk)
			var eye := MeshInstance3D.new()
			var middle := (turn + next) / 2.0
			eye.mesh = Shapes.sphere(Vector3(0.009, 0.014, 0.0024), Blocks.material("#b08a45 r0.34 m0.85"), 8)
			eye.position = Vector3(sin(middle) * 0.158, cos(middle) * 0.158, i * 0.0007)
			root.add_child(eye)


func _on_used(player: Player) -> void:
	if taken:
		if Hands.has(self, "ivory_fan"):
			Hands.of(player).discard()
			taken = false
			_show()
		return
	_held = Held.new(&"ivory_fan", "Ivory fan", Vector3(0.1, 0.03, 0.2))
	var blade := Node3D.new()
	_held.add_child(blade)
	draw(blade, 1.0)
	_held.pose = Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(0.17, -0.27, -0.42))
	_held.verb = "Fan yourself"
	var held := _held
	_held.on_use = func(by: Player) -> void:
		Sounds.play(held, "restaurant_salon_fan", Vector3.ZERO, -8.0)
		var beat := held.create_tween()
		for i: int in 3:
			beat.tween_property(blade, ^"rotation:x", 0.5, 0.14)
			beat.tween_property(blade, ^"rotation:x", -0.35, 0.14)
		beat.tween_property(blade, ^"rotation:x", 0.0, 0.1)
		beat.tween_callback(_stir.bind(by))
	taken = true
	_show()
	Hands.of(player).take(_held)


## Candles near enough go out.
func _stir(player: Player) -> void:
	for node: Node in get_tree().get_nodes_in_group(RestSalonCandelabrum.GROUP):
		var candles := node as RestSalonCandelabrum
		var way := candles.global_position + Vector3.UP * 0.5 - player.camera.global_position
		if candles.lit and way.length() < REACH and way.normalized().dot(-player.camera.global_basis.z) > 0.7:
			candles.burn(false)
			Captions.say(self, "The candles were enjoying themselves.")
			return


func _show() -> void:
	_rest.visible = not taken
	_touch.prompt = "Put the fan back" if taken else "Take the ivory fan"


func capture() -> Variant:
	return null # It is back on its stand next time.


func restore(_state: Variant) -> void:
	taken = false
	_show()
