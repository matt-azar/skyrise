extends Prop
## A room that is taken: a door and a curtained window. Whoever is inside has
## the television on, and turns it off when somebody knocks.

@export var room := "203"

var lit := false

var _pane: MeshInstance3D
var _crack: MeshInstance3D
var _set: AudioStreamPlayer3D
var _wait := 0.0
var _time := 0.0
var _hushed := 0.0


func _ready() -> void:
	words(room, 0.13, Vector3(-0.95, 1.62, 0.035), Color(0.85, 0.88, 0.86), "round").shaded = true
	_pane = part(_quad(Vector2(1.44, 1.14)), Vector3(0.95, 1.5, 0.012))
	_crack = box(Vector3(0.9, 0.008, 0.008), Vector3(-0.95, 0.012, 0.02), "#cfe4ff g0.9")
	handle("Knock", Vector3(0.8, 1.3, 0.06), Vector3(-0.87, 1.3, 0.03), _knock)
	handle("Try the door", Vector3(0.18, 0.3, 0.1), Vector3(-0.6, 1.0, 0.06), func(_player: Player) -> void:
		sound("reststop_locked", Vector3(-0.6, 1.0, 0), -6.0))
	_set = loop("loop_reststop_murmur", Vector3(0, 1.2, -0.6), -19.0, 7.0)
	_time = room.to_float()
	var stop := RestStop.of(self)
	stop.changed.connect(func(key: StringName) -> void:
		if key == &"sign_no":
			_wait = randf_range(0.5, 4.0))
	_light(_wanted())


## With NO lit every room is taken. Otherwise only this one.
func _wanted() -> bool:
	return room == "204" or bool(RestStop.of(self).value(&"sign_no", false))


func _process(delta: float) -> void:
	_time += delta
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_light(_wanted())
	if _hushed > 0.0:
		_hushed -= delta
		if _hushed <= 0.0:
			_light(_wanted())
	if lit:
		var flicker := 0.55 + 0.25 * sin(_time * 1.9) * sin(_time * 0.7) + (0.25 if fmod(_time, 5.3) < 2.1 else 0.0)
		(_pane.mesh.surface_get_material(0) as StandardMaterial3D).emission_energy_multiplier = flicker * 0.5


func _knock(_player: Player) -> void:
	sound("reststop_knock", Vector3(-0.95, 1.4, 0), -6.0, randf_range(0.96, 1.04))
	if lit:
		await get_tree().create_timer(0.9, false).timeout
		_light(false)
		_hushed = 11.0
		fact("reststop_knock_" + room)


func _light(now: bool) -> void:
	lit = now
	_crack.visible = now
	var glass := _pane.mesh.surface_get_material(0) as StandardMaterial3D
	glass.emission_enabled = now
	if now:
		_set.play()
	else:
		_set.stop()


func _quad(size: Vector2) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = size
	var cloth := StandardMaterial3D.new()
	cloth.albedo_texture = load("res://art/textures/reststop/curtain.png") as Texture2D
	cloth.albedo_color = Color(0.5, 0.62, 0.62)
	cloth.roughness = 0.9
	cloth.emission = Color(0.55, 0.75, 1.0)
	cloth.emission_texture = cloth.albedo_texture
	cloth.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	quad.material = cloth
	return quad
