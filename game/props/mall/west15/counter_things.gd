extends Prop
## What lies on Marlowe's counter: a service bell and a tape measure.

const Stock := preload("res://game/props/mall/west15/stock.gd")
const FAR := 9.0

var _rings := 0
var _tape: Node3D
var _tape_handle: Interactable


func _ready() -> void:
	lathe([Vector2(0.05, 0), Vector2(0.052, 0.008), Vector2(0.042, 0.03), Vector2(0.02, 0.045), Vector2(0.006, 0.048), Vector2(0.006, 0.062), Vector2(0, 0.063)], Vector3(0.2, 0, 0), "brass")
	handle("Ring for service", Vector3(0.14, 0.1, 0.14), Vector3(0.2, 0.045, 0), func(_player: Player) -> void:
		sound("order_bell", Vector3(0.2, 0.05, 0), -4.0, 1.2)
		get_tree().call_group(Stock.FOLK, &"call_to_till")
		_rings += 1
		Captions.say(self, ["Somebody will be with you shortly.", "Somebody heard you the first time.", "Turn around slowly."][mini(_rings - 1, 2)]))
	_tape = pivot(Vector3(-0.2, 0, 0.02))
	_make_tape(_tape)
	_tape_handle = handle("Take the tape measure", Vector3(0.14, 0.09, 0.14), Vector3(-0.2, 0.04, 0.02), _take_tape)


func _process(_delta: float) -> void:
	var gone := Hands.has(self, "mall_tape")
	_tape.visible = not gone
	_tape_handle.prompt = "Put back the tape measure" if gone else "Take the tape measure"


func _take_tape(player: Player) -> void:
	if Hands.has(self, "mall_tape"):
		Hands.of(player).discard()
		return
	var held := Held.new(&"mall_tape", "Tape measure", Vector3(0.07, 0.05, 0.07))
	held.verb = "Measure"
	held.pose = Transform3D(Basis.from_euler(Vector3(0.5, 0.4, 0)), Vector3(0.16, -0.18, -0.38))
	_make_tape(held)
	held.on_use = _measure
	Hands.of(player).take(held)


func _make_tape(parent: Node3D) -> void:
	cylinder(0.034, 0.02, Vector3(0, 0.01, 0), "#f0d060 r0.6", parent)
	cylinder(0.012, 0.022, Vector3(0, 0.011, 0), "#1d1f24 r0.5", parent)
	box(Vector3(0.09, 0.001, 0.018), Vector3(0.05, 0.001, 0.028), "#f0d060 r0.6", parent)


## Reads the distance to whatever is ahead, in feet and inches.
static func _measure(player: Player) -> void:
	var from := player.camera.global_position
	var ahead := -player.camera.global_basis.z
	var query := PhysicsRayQueryParameters3D.create(from, from + ahead * FAR, 1, [player.get_rid()])
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	Sounds.play(player, "mall_w15_tape", Vector3(0, 1.4, 0), -8.0, randf_range(0.95, 1.05))
	if hit.is_empty():
		Captions.say(player, "Farther than the tape goes.")
		return
	var strip := MeshInstance3D.new()
	var start := from + player.camera.global_basis * Vector3(0.14, -0.16, -0.36)
	var long := start.distance_to(hit.position)
	strip.mesh = Blocks.box_mesh(Vector3(0.018, 0.001, long), "#f0d060 r0.6")
	player.get_parent().add_child(strip)
	strip.global_transform = Transform3D(Basis.looking_at((hit.position - start).normalized(), Vector3.UP if absf(ahead.y) < 0.95 else Vector3.RIGHT), (start + hit.position) / 2.0)
	var tween := strip.create_tween()
	tween.tween_interval(1.4)
	tween.tween_property(strip, "scale:z", 0.02, 0.15)
	tween.tween_callback(strip.queue_free)
	if hit.collider is AnimatableBody3D and (hit.collider as Node).get_parent().is_in_group(Stock.FOLK):
		Captions.say(player, "Five feet eleven. The tag says five feet ten.")
		return
	var inches := roundi(from.distance_to(hit.position) / 0.0254)
	Captions.say(player, "%d feet %d. %s" % [inches / 12, inches % 12, ["Noted.", "It looks shorter from here.", "The same as last time, more or less.", "Wide enough for a sofa."][inches % 4]])
