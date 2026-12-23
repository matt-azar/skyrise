extends Prop
## Eight flavors, one cup, any mixture.

const FULL := 1.0
const CUP := 0.13
const NOZZLES := 0.115 # Between two nozzles.

var _station: PropStation
var _cup: Node3D
var _drink: MeshInstance3D
var _stream: MeshInstance3D
var _pouring: AudioStreamPlayer3D
var _flavor := 0
var _level := 0.0
var _mix := Color.BLACK
var _parts: Dictionary[String, float] = {}
var _ice := 0


func _ready() -> void:
	var sodas: Array = FoodCourt.data().sodas
	for i: int in sodas.size():
		var x := _x(i)
		var tint := String(sodas[i].color)
		if i < sodas.size() - 1:
			box(Vector3(0.1, 0.17, 0.006), Vector3(x, 1.63, 0.171), tint + " r0.3 g0.5")
			var label := words(sodas[i].name, 0.021, Vector3(x, 1.63, 0.176), Color.WHITE, "round")
			label.width = 90.0 / (0.021 / 64.0) / 1000.0
			label.autowrap_mode = TextServer.AUTOWRAP_WORD
		cylinder(0.011, 0.06, Vector3(x, 1.41, 0.17), "#202226 r0.4")
	_pouring = loop("loop_soda", Vector3(0, 1.3, 0.2), -10.0)
	_station = station("Pour a drink", "", Vector3(1.0, 0.75, 0.2), Vector3(0, 1.4, 0.24), Vector3(0, 1.62, 0.95), Vector3(0, 1.36, 0.1))
	_station.began.connect(_start)
	_station.finished.connect(_stop)
	_station.pressed.connect(_on_pressed)
	_stream = cylinder(0.004, 1.0, Vector3.ZERO, "#ffffff r0.2")
	_stream.mesh = _stream.mesh.duplicate()
	_stream.hide()


func _x(flavor: int) -> float:
	return (flavor - 3.5) * NOZZLES


func _start() -> void:
	_level = 0.0
	_ice = 0
	_parts.clear()
	_cup = pivot(Vector3(_x(_flavor), 1.17, 0.17))
	_cup.add_child(_make_cup())
	_drink = cylinder(0.03, 1.0, Vector3.ZERO, "#000000", _cup)
	_drink.mesh = _drink.mesh.duplicate()
	_drink.hide()
	_describe()


func _stop() -> void:
	_pouring.stop()
	_stream.hide()
	if _level > 0.02 and is_inside_tree():
		_take()
	if _cup != null:
		_cup.queue_free()
		_cup = null


func _on_pressed(event: InputEvent) -> void:
	var step := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
	if step != 0:
		_flavor = posmod(_flavor + step, 8)
		_describe()
	elif event.is_action_pressed(&"extra") and _ice < 4:
		_ice += 1
		_level = minf(_level + 0.05, FULL)
		sound("ice_drop", Vector3(0, 1.2, 0.2), -8.0)
		for i: int in 2:
			var cube := box(Vector3.ONE * 0.018, Vector3(randf_range(-0.014, 0.014), 0.02 + _ice * 0.018, randf_range(-0.014, 0.014)), "#e8f4ff r0.1 a0.6", _cup)
			cube.rotation = Vector3(randf(), randf(), randf()) * 3.0


func _describe() -> void:
	_station.say_hint("%s      [A] [D]  Flavor   [Space]  Pour   [Q]  Ice   [Esc]  Take the cup" % FoodCourt.data().sodas[_flavor].name)


func _process(delta: float) -> void:
	if not _station.in_use() or _cup == null:
		return
	_cup.position.x = lerpf(_cup.position.x, _x(_flavor), 1.0 - exp(-12.0 * delta))
	var pouring := _station.is_held() and absf(_cup.position.x - _x(_flavor)) < 0.02
	_stream.visible = pouring
	if pouring != _pouring.playing:
		if pouring:
			_pouring.play()
		else:
			_pouring.stop()
	if not pouring:
		return
	var soda: Dictionary = FoodCourt.data().sodas[_flavor]
	var tint := Color(String(soda.color))
	if _level < FULL:
		var added := delta * 0.28
		_mix = tint if _level <= 0.0 else _mix.lerp(tint, added / (_level + added))
		_level += added
		_parts[soda.name] = _parts.get(soda.name, 0.0) + added
	_pouring.pitch_scale = 0.85 + _level * 0.5
	var top := _show_drink(_drink, _level, _mix)
	var from := 1.38
	var to := 1.17 + top
	_stream.position = Vector3(_x(_flavor), (from + to) / 2.0, 0.17)
	_stream.scale = Vector3(1, from - to, 1)
	(_stream.mesh as CylinderMesh).material = _liquid(tint, soda.name == "Unlabeled")


## Fits the liquid to its level and returns the height of its surface.
static func _show_drink(drink: MeshInstance3D, level: float, tint: Color) -> float:
	var top := 0.006 + level * (CUP - 0.016)
	var mesh := drink.mesh as CylinderMesh
	mesh.height = 1.0
	mesh.bottom_radius = 0.027
	mesh.top_radius = 0.027 + 0.0095 * level
	mesh.material = _liquid(tint, false)
	drink.scale = Vector3(1, maxf(top - 0.004, 0.001), 1)
	drink.position.y = (top + 0.004) / 2.0
	drink.visible = level > 0.01
	return top


static func _liquid(tint: Color, glows: bool) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.08
	material.emission_enabled = true
	material.emission = tint
	material.emission_energy_multiplier = 1.2 if glows else 0.12
	return material


static func _make_cup() -> MeshInstance3D:
	var cup := MeshInstance3D.new()
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.85, 0.95, 0.95, 0.35)
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.roughness = 0.15
	cup.mesh = Shapes.lathe(PackedVector2Array([Vector2(0, 0.002), Vector2(0.028, 0.002), Vector2(0.038, CUP), Vector2(0.04, CUP)]), paint)
	return cup


func _take() -> void:
	var best := ""
	for flavor: String in _parts:
		if best.is_empty() or _parts[flavor] > _parts[best]:
			best = flavor
	var title := best if not best.is_empty() else "Cup of ice"
	if _parts.size() > 1:
		title = "%s, mixed" % best
	var cup := Held.new(&"drink", title, Vector3(0.08, CUP, 0.08))
	cup.add_child(_make_cup())
	var drink := MeshInstance3D.new()
	drink.mesh = CylinderMesh.new()
	cup.add_child(drink)
	_show_drink(drink, _level, _mix)
	var straw := cylinder(0.003, 0.19, Vector3(0.012, 0.1, 0), "#e8503a r0.4", cup)
	straw.rotation.z = -0.16
	cup.data = {"level": _level}
	cup.verb = "Drink"
	var tint := _mix
	cup.on_use = func(player: Player) -> void:
		var left: float = cup.data.level
		if left <= 0.0:
			return
		cup.data.level = maxf(left - 0.17, 0.0)
		_show_drink(drink, cup.data.level, tint)
		Sounds.play(player.camera, "slurp", Vector3(0, -0.1, -0.3), -10.0, 0.9 + 0.3 * (1.0 - left))
		if best == "Unlabeled":
			Captions.say(cup, "It tastes like the smell of a stairwell. You would drink it again.")
		if cup.data.level <= 0.0:
			cup.title = "Empty cup"
			cup.verb = ""
		Hands.of(player).describe()
	Hands.of(_station.get_tree().get_first_node_in_group(&"player") as Player).take(cup)
