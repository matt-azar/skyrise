extends Prop
## Hold the lever and build the tallest swirl that will stand.

const FLAVORS: Array[Array] = [["Vanilla", "#f8eed8"], ["Chocolate", "#6a3c22"], ["Twist", ""]]
const RING := 0.03
const RISE := 0.016 # For one turn.
const SWAYS := 8.5 # Turns from which it begins to sway.
const FALLS := 11.0

var _station: PropStation
var _cone: Node3D
var _swirl: MeshInstance3D
var _path := PackedVector3Array()
var _angle := 0.0
var _flavor := 0
var _hum: AudioStreamPlayer3D
var _redraw := 0.0


func _ready() -> void:
	_hum = loop("loop_freezer", Vector3(0, 1.3, 0.1), -14.0)
	_station = station("Make a cone", "", Vector3(0.5, 0.7, 0.2), Vector3(0, 1.35, 0.32), Vector3(0.12, 1.42, 0.78), Vector3(0, 1.25, 0.24))
	_station.began.connect(_start)
	_station.finished.connect(_stop)
	_station.pressed.connect(_on_pressed)


func _start() -> void:
	_path.clear()
	_angle = 0.0
	_cone = pivot(Vector3(0, 1.08, 0.24))
	_cone.add_child(_make_cone())
	_swirl = part(ArrayMesh.new(), Vector3.ZERO, _cone)
	_hum.play()
	_describe()


func _on_pressed(event: InputEvent) -> void:
	var step := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
	if step != 0 and _path.is_empty():
		_flavor = posmod(_flavor + step, FLAVORS.size())
		_describe()


func _describe() -> void:
	_station.say_hint("%s      [A] [D]  Flavor   [Space]  Hold to fill   [Esc]  Take the cone" % FLAVORS[_flavor][0])


func _process(delta: float) -> void:
	if _cone == null or not _station.is_held():
		return
	_angle += delta * 5.0
	var turns := _angle / TAU
	var out := maxf(RING * (1.0 - turns * 0.09), 0.004)
	_path.append(Vector3(cos(_angle) * out, 0.118 + turns * RISE, sin(_angle) * out))
	_cone.position.y = 1.08 - turns * RISE * 0.6
	_redraw -= delta
	if _redraw <= 0.0 and _path.size() > 2:
		_redraw = 0.05
		_swirl.mesh = _swirl_mesh(_path)
	_cone.rotation.z = 0.13 * smoothstep(SWAYS, FALLS, turns) * sin(_angle * 1.7)
	if turns > FALLS:
		_collapse()


func _collapse() -> void:
	_path.clear()
	_angle = 0.0
	_swirl.mesh = ArrayMesh.new()
	_cone.position.y = 1.08
	_cone.rotation.z = 0.0
	sound("splat", Vector3(0, 1.1, 0.2), -4.0)
	Captions.say(self, "That was too tall. It fell over.")


func _swirl_mesh(path: PackedVector3Array) -> ArrayMesh:
	var tint: String = FLAVORS[_flavor][1]
	if not tint.is_empty():
		return Shapes.tube(path, 0.0135, Blocks.material(tint + " r0.45"), 8)
	# Two flavors side by side.
	var both := ArrayMesh.new()
	for side: int in 2:
		var half := PackedVector3Array()
		for point: Vector3 in path:
			var flat := Vector3(point.x, 0, point.z).normalized()
			half.append(point + flat * (0.006 if side == 0 else -0.006))
		var tube_mesh := Shapes.tube(half, 0.0095, Blocks.material(String(FLAVORS[side][1]) + " r0.45"), 7)
		both.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, Shapes.arrays_of(tube_mesh))
		both.surface_set_material(side, tube_mesh.surface_get_material(0))
	return both


static func _make_cone() -> MeshInstance3D:
	var cone := MeshInstance3D.new()
	var waffle := (Blocks.material("#d8a050 r0.8") as StandardMaterial3D).duplicate() as StandardMaterial3D
	waffle.cull_mode = BaseMaterial3D.CULL_DISABLED
	cone.mesh = Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.034, 0.115), Vector2(0.038, 0.116), Vector2(0.038, 0.128), Vector2(0.034, 0.128)]), waffle)
	return cone


func _stop() -> void:
	_hum.stop()
	if _path.size() > 30 and is_inside_tree():
		var turns := _angle / TAU
		var held := Held.new(&"cone", "%s cone" % FLAVORS[_flavor][0], Vector3(0.07, 0.2, 0.07))
		held.add_child(_make_cone())
		var top := part(_swirl_mesh(_path), Vector3.ZERO, held)
		var path := _path.duplicate()
		held.data = {"licks": 5}
		held.verb = "Lick"
		held.on_use = func(player: Player) -> void:
			held.data.licks -= 1
			Sounds.play(player.camera, "bite" if held.data.licks <= 0 else "slurp", Vector3(0, -0.1, -0.3), -12.0, 1.3)
			if held.data.licks > 0:
				top.mesh = _swirl_mesh(path.slice(0, maxi(path.size() * held.data.licks / 5, 4)))
			else:
				Hands.of(player).discard()
		Hands.of(get_tree().get_first_node_in_group(&"player") as Player).take(held)
		var best := float(Facts.value("food_court.tallest_cone", 0.0))
		if turns > best:
			Facts.put("food_court.tallest_cone", turns)
			Captions.say(self, "%.1f turns. Your tallest yet." % turns)
		else:
			Captions.say(self, "%.1f turns. Your tallest is %.1f." % [turns, best])
	if _cone != null:
		_cone.queue_free()
		_cone = null
