class_name FreightPlatformScale
extends Prop
## A scale in the floor for whole pallets, with a dial on a post. It reads right
## for freight. A person weighs twice what they should.

const SIDE := 1.7
const PERSON := 164
const MOST := 5000.0

var pounds := 0

var _needle: Node3D
var _text: Label3D
var _tween: Tween


func _ready() -> void:
	add_to_group(&"freight_scale")
	var face := pivot(Vector3(0, 1.62, -1.02))
	for i: int in 11:
		var angle := lerpf(2.5, -2.5, i / 10.0)
		words(str(i * 5) if i % 2 == 0 else "·", 0.045, Vector3(-sin(angle) * 0.2, cos(angle) * 0.2, 0.062), Color("2a2622"), "sign", face)
	words("HUNDREDS OF POUNDS", 0.022, Vector3(0, 0.08, 0.062), Color("7a2a22"), "sign", face)
	_text = words("0", 0.06, Vector3(0, -0.1, 0.062), Color("7a2a22"), "typed", face)
	_needle = pivot(Vector3(0, 0, 0.066), face)
	box(Vector3(0.01, 0.2, 0.003), Vector3(0, 0.07, 0), "#8f2f22 r0.4", _needle)
	cylinder(0.02, 0.01, Vector3.ZERO, "#2a2622 r0.4", _needle).rotation.x = PI / 2.0
	_needle.rotation.z = 2.5


func holds(at: Vector3) -> bool:
	var here := to_local(at)
	return absf(here.x) < SIDE / 2.0 and absf(here.z) < SIDE / 2.0 and here.y > -0.05 and here.y < 3.5


func _process(_delta: float) -> void:
	if Engine.get_process_frames() % 12 != 0:
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.global_position.distance_squared_to(global_position) > 900.0:
		return
	var total := PERSON * 2 if holds(player.global_position) and player.station == null else 0
	for node: Node in get_tree().get_nodes_in_group(FreightPallet.GROUP):
		var pallet := node as FreightPallet
		if holds(pallet.global_position) and not _is_carried(pallet):
			total += pallet.pounds()
	if total == pounds:
		return
	pounds = total
	_text.text = str(total)
	sound("freight_scale", Vector3(0, 1.5, -1.0), -4.0, 0.8)
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_needle, "rotation:z", lerpf(2.5, -2.5, clampf(total / MOST, 0.0, 1.0)), 1.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _is_carried(pallet: FreightPallet) -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"freight_forklifts"):
		if (node as FreightForklift).carries(pallet.number):
			return true
	return false
