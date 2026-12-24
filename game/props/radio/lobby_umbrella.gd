extends Prop
## A coat stand with one umbrella on it, still wet.

const RIBS := 8

var taken := false

var _umbrella: Node3D
var _handle: Interactable
var _drip: MeshInstance3D
var _wait := 3.0


func _ready() -> void:
	_umbrella = pivot(Vector3(0.17, 0.1, 0.02))
	_umbrella.rotation.z = 0.07
	_make(_umbrella, false)
	_drip = ball(0.005, Vector3(0.17, 0.09, 0.02), "#cfe0e4 r0.05 a0.7")
	_drip.hide()
	_handle = handle("Take the umbrella", Vector3(0.24, 0.95, 0.24), Vector3(0.2, 0.55, 0.02), _take)


func _process(delta: float) -> void:
	if taken:
		return
	_wait -= delta
	if _wait < 0.0:
		_wait = randf_range(3.0, 7.0)
		_drip.show()
		_drip.position.y = 0.09
		var tween := create_tween()
		tween.tween_property(_drip, "position:y", 0.005, 0.13).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tween.tween_callback(func() -> void:
			_drip.hide()
			sound("radio_drip", Vector3(0.17, 0, 0), -17.0, randf_range(0.9, 1.15)))


func _take(player: Player) -> void:
	if taken:
		if Hands.has(self, "umbrella"):
			Hands.of(player).discard()
			taken = false
			_umbrella.show()
			_handle.prompt = "Take the umbrella"
		return
	taken = true
	_umbrella.hide()
	_handle.prompt = "Hang the umbrella up"
	sound("radio_umbrella", Vector3(0.2, 0.6, 0), -16.0, 1.3)
	var umbrella := Held.new(&"umbrella", "Wet umbrella", Vector3(0.12, 0.9, 0.12))
	var closed := pivot(Vector3.ZERO, umbrella)
	var open := pivot(Vector3.ZERO, umbrella)
	_make(closed, false)
	_make(open, true)
	open.hide()
	var shut := Transform3D(Basis(Vector3(0, 0, 1), -0.25), Vector3(0.3, -0.75, -0.6))
	var up := Transform3D(Basis(Vector3(1, 0, 0), 0.18), Vector3(0.22, -0.3, -0.42))
	umbrella.pose = shut
	umbrella.verb = "Open"
	umbrella.on_use = func(by: Player) -> void:
		open.visible = not open.visible
		closed.visible = not open.visible
		umbrella.verb = "Close" if open.visible else "Open"
		umbrella.pose = up if open.visible else shut
		umbrella.transform = umbrella.pose
		Sounds.play(by.camera, "radio_umbrella", Vector3(0, 0, -0.4), -10.0)
		if open.visible:
			Captions.say(self, "It is raining a little, under here.")
		Hands.of(by).describe()
	Hands.of(player).take(umbrella)


## Built upright, point up when open and point down when closed.
func _make(root: Node3D, open: bool) -> void:
	if not open:
		lathe([Vector2(0, 0), Vector2(0.004, 0.03), Vector2(0.012, 0.06), Vector2(0.036, 0.34), Vector2(0.03, 0.5), Vector2(0.012, 0.56), Vector2(0, 0.565)], Vector3.ZERO, "#1f4a4c r0.25", root)
		lathe([Vector2(0.034, 0), Vector2(0.038, 0.002), Vector2(0.036, 0.018), Vector2(0.033, 0.02)], Vector3(0, 0.36, 0), "#163638 r0.3", root)
		cylinder(0.005, 0.2, Vector3(0, 0.64, 0), "chrome", root)
		_crook(root, 0.72, 1.0)
		return
	cylinder(0.005, 0.72, Vector3(0, 0.36, 0), "chrome", root)
	_crook(root, 0.02, -1.0)
	var paint := Blocks.paint("#1f4a4c r0.3").duplicate() as StandardMaterial3D
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	var canopy := Shapes.lathe(PackedVector2Array([Vector2(0.5, 0), Vector2(0.44, 0.07), Vector2(0.32, 0.145), Vector2(0.17, 0.19), Vector2(0, 0.205)]), paint, RIBS)
	part(canopy, Vector3(0, 0.5, 0), root)
	for i: int in RIBS:
		var angle := TAU * i / RIBS
		var way := Vector3(sin(angle), 0, cos(angle))
		tube([way * 0.495 + Vector3(0, 0.497, 0), way * 0.32 + Vector3(0, 0.638, 0), Vector3(0, 0.698, 0)], 0.002, "#b8b4ac r0.3 m0.8", root)


func _crook(root: Node3D, at: float, way: float) -> void:
	var path: Array[Vector3] = [Vector3(0, at, 0), Vector3(0, at + way * 0.1, 0)]
	for i: int in 9:
		var angle := PI * i / 8.0
		path.append(Vector3(0.03 - cos(angle) * 0.03, at + way * (0.1 + sin(angle) * 0.03), 0))
	tube(path, 0.009, "#7a4420 r0.35", root)
