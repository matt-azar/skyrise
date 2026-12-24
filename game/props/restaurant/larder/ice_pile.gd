extends Prop
## Blocks of lake ice in sawdust. Something is frozen in the one at the front: brush it
## clean and look.

var clean := false

var _dust: MeshInstance3D
var _watch: Node3D
var _hand: Node3D
var _tick: AudioStreamPlayer3D
var _handle: Interactable


func _ready() -> void:
	remember()
	var mold := RestLarderMold.new()
	var chance := RandomNumberGenerator.new()
	chance.seed = 5
	for i: int in 170:
		mold.add(Shapes.sphere(Vector3(0.05, 0.012, 0.035) * chance.randf_range(0.4, 1.2), null, 4), Transform3D(Basis(Vector3.UP, chance.randf() * TAU), Vector3(chance.randf_range(-0.19, 0.19), 0.002, chance.randf_range(-0.14, 0.14))), Color("c79a5e").lerp(Color("e2c088"), chance.randf()))
	_dust = part(mold.mesh(RestLarderMold.paint(0.95)), Vector3(0.0, 0.352, 0.3))
	_watch = pivot(Vector3(0.0, 0.3, 0.3))
	_watch.rotation = Vector3(0.35, 0.3, 0.2)
	lathe([Vector2(0, -0.006), Vector2(0.028, -0.006), Vector2(0.032, 0), Vector2(0.028, 0.006), Vector2(0, 0.007)], Vector3.ZERO, "#b08a45 r0.3 m0.85", _watch)
	cylinder(0.026, 0.001, Vector3(0, 0.0078, 0), "#f2ecda r0.6", _watch)
	box(Vector3(0.0016, 0.0006, 0.015), Vector3(0, 0.009, -0.006), "#1d1a18 r0.6", _watch).rotation.y = 0.0
	_hand = pivot(Vector3(0, 0.0095, 0), _watch)
	box(Vector3(0.001, 0.0006, 0.021), Vector3(0, 0, -0.009), "#8c1f1c r0.6", _hand)
	tube([Vector3(0, 0, -0.03), Vector3(0.01, -0.01, -0.06), Vector3(-0.02, -0.03, -0.09), Vector3(0.01, -0.05, -0.12)], 0.0018, "#b08a45 r0.3 m0.85", _watch)
	_tick = loop("loop_hotel_tick", Vector3(0, 0.3, 0.3), -18.0, 3.0)
	_handle = handle("Brush off the sawdust", Vector3(0.44, 0.3, 0.36), Vector3(0, 0.27, 0.32), func(_player: Player) -> void:
		if not clean:
			sound("restaurant_larder_brush", Vector3(0, 0.36, 0.3), -8.0)
			_show(true)
			Captions.say(self, "There is a watch in the ice. Gaspard says it keeps better time in there.")
		else:
			sound("restaurant_larder_brush", Vector3(0, 0.36, 0.3), -8.0, 0.9)
			_show(false))
	_show(false)
	Blocks.light_from_probes(self)


func _show(now: bool) -> void:
	clean = now
	_dust.visible = not clean
	_handle.prompt = "Cover it again" if clean else "Brush off the sawdust"
	set_process(clean)
	if clean:
		_tick.play()
	else:
		_tick.stop()


func _process(delta: float) -> void:
	_hand.rotate_y(-delta * TAU / 60.0)


func capture() -> Dictionary:
	return {"clean": clean}


func restore(state: Dictionary) -> void:
	_show(bool(state.get("clean", false)))
