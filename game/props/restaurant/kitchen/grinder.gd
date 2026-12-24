extends Prop
## A box mill for pepper and coffee, with a crank on top and a drawer below.

const FULL := 4

var ground := 0
var open := false

var _crank: Node3D
var _drawer: Node3D
var _heap: MeshInstance3D
var _pull: Interactable
var _noise: AudioStreamPlayer3D
var _turning := false


func _ready() -> void:
	remember()
	part(RestKitchen.join([[RestKitchen.block(Vector3(0.17, 0.17, 0.17), "#7a4a28 r0.5", 0.008), Vector3(0, 0.095, 0)], [RestKitchen.block(Vector3(0.2, 0.015, 0.2), "#5c3520 r0.5", 0.006), Vector3(0, 0.0085, 0)], [RestKitchen.block(Vector3(0.19, 0.012, 0.19), "#5c3520 r0.5", 0.005), Vector3(0, 0.183, 0)],
		[RestKitchen.turned([0, 0.188, 0.03, 0.188, 0.07, 0.24, 0.066, 0.243, 0.026, 0.196, 0, 0.196], RestKitchen.BRASS), Vector3.ZERO], [Blocks.cylinder_mesh(Vector3(0.11, 0.02, 0.11), "#2a1a10 r0.7"), Vector3(0, 0.222, 0)]]), Vector3.ZERO)
	_crank = pivot(Vector3(0, 0.235, 0))
	part(RestKitchen.join([[RestKitchen.bar([Vector3(0, -0.02, 0), Vector3(0, 0.05, 0), Vector3(0.05, 0.065, 0), Vector3(0.12, 0.055, 0)], 0.006, RestKitchen.BRASS), Vector3.ZERO], [RestKitchen.turned([0, 0, 0.011, 0, 0.016, 0.02, 0.012, 0.04, 0, 0.044], RestKitchen.DARK, 12), Vector3(0.12, 0.058, 0)]]), Vector3.ZERO, _crank)
	_drawer = pivot(Vector3(0, 0.055, 0.08))
	part(RestKitchen.block(Vector3(0.13, 0.06, 0.012), "#8a5a34 r0.5", 0.004), Vector3(0, 0, 0.008), _drawer)
	part(RestKitchen.block(Vector3(0.12, 0.008, 0.12), "#c8a878 r0.8"), Vector3(0, -0.02, -0.055), _drawer)
	ball(0.009, Vector3(0, 0, 0.02), RestKitchen.BRASS, _drawer)
	_heap = part(RestKitchen.turned([0.05, 0, 0.03, 0.018, 0, 0.028], "#3a2616 r0.95", 14), Vector3(0, -0.016, -0.05), _drawer)
	_noise = loop("loop_grinder", Vector3(0, 0.2, 0), -14.0, 7.0)
	_noise.pitch_scale = 0.7
	handle("Turn the crank", Vector3(0.28, 0.16, 0.26), Vector3(0, 0.27, 0), func(_player: Player) -> void: _turn())
	_pull = handle("", Vector3(0.16, 0.12, 0.1), Vector3(0, 0.07, 0.1), func(_player: Player) -> void:
		_slide(not open)
		sound("drawer_open" if open else "drawer_close", Vector3(0, 0.05, 0.1), -14.0, 1.4)
		if open:
			Captions.say(self, "Empty, and smelling of every morning since 1900." if ground == 0 else "Ground as fine as Odile likes it."))
	Blocks.light_from_probes(self)
	_slide(false, true)


func capture() -> Variant:
	return {"ground": ground, "open": open}


func restore(state: Variant) -> void:
	ground = int((state as Dictionary).get("ground", 0))
	_slide(bool((state as Dictionary).get("open", false)), true)


func _slide(now: bool, at_once := false) -> void:
	open = now
	_pull.prompt = "Close the drawer" if now else "Open the drawer"
	_heap.visible = ground > 0
	_heap.scale = Vector3.ONE * (0.5 + 0.5 * ground / FULL)
	if at_once:
		_drawer.position.z = 0.16 if now else 0.08
	else:
		create_tween().tween_property(_drawer, "position:z", 0.16 if now else 0.08, 0.25)


func _turn() -> void:
	if _turning:
		return
	if ground >= FULL:
		Captions.say(self, "The drawer is full. You tip it in the tin and start over.")
		ground = 0
		_slide(open, true)
		return
	_turning = true
	_noise.play()
	var spin := create_tween()
	spin.tween_property(_crank, "rotation:y", _crank.rotation.y - TAU * 3.0, 1.9).set_trans(Tween.TRANS_SINE)
	spin.tween_callback(func() -> void:
		_noise.stop()
		_turning = false
		ground += 1
		_slide(open, true))
