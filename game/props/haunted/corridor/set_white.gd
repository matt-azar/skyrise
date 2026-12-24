extends Prop
## An empty white room and a piece of blue chalk. What is drawn on the walls is
## there. The door drawn on the far wall is the way out, or a way out.

const DRAWINGS := "res://art/textures/haunted_corridor/chalk_%s.webp"
## What the chalk draws, in turn: picture, size, middle and which way it faces.
const NEXT: Array[Array] = [
	["window", Vector2(1.1, 1.1), Vector3(-2.49, 1.5, -2.4), PI / 2.0],
	["chair", Vector2(0.6, 0.9), Vector3(2.49, 0.46, -2.0), -PI / 2.0],
	["cat", Vector2(0.4, 0.4), Vector3(2.485, 0.7, -2.02), -PI / 2.0],
]
const DOOR := Vector3(0, 1.0, -4.93)

var drawn := 0

var _made: Array[MeshInstance3D] = []
var _dark: MeshInstance3D
var _door: Interactable
var _knocked := false
var _busy := false


func _ready() -> void:
	remember()
	_sheet("door", Vector2(0.93, 2.0), DOOR, 0.0)
	_dark = box(Vector3(0.82, 1.9, 0.004), DOOR + Vector3(0, -0.04, 0), "#020203 r1")
	_dark.scale.x = 0.001
	_dark.visible = false
	for next: Array in NEXT:
		var made := _sheet(next[0], next[1], next[2], next[3])
		made.visible = false
		_made.append(made)
	_door = handle("Knock on the drawing", Vector3(0.9, 2.0, 0.08), DOOR, _on_door)
	handle("Draw something", Vector3(0.24, 0.16, 0.2), Vector3(0.85, 0.07, -4.58), func(_player: Player) -> void: draw_next())
	var light := lamp(Vector3(0, 2.4, -2.4), Color.WHITE, 2.4, 7.0)
	light.light_specular = 0.0
	Blocks.light_from_probes(self)


func capture() -> Variant:
	return drawn


func restore(state: Variant) -> void:
	drawn = int(state)
	for i: int in _made.size():
		_made[i].visible = i < drawn


func draw_next() -> void:
	if drawn >= NEXT.size():
		Captions.say(self, "That is all the room needs.")
		return
	var made := _made[drawn]
	drawn += 1
	made.visible = true
	made.transparency = 1.0
	sound("penthouse_chalk", made.position, -4.0)
	create_tween().tween_property(made, "transparency", 0.0, 1.2)
	if drawn == NEXT.size():
		await get_tree().create_timer(2.6, false).timeout
		if is_visible_in_tree():
			sound("greenhouse_purr", made.position, -8.0)


func _on_door(player: Player) -> void:
	if _busy:
		return
	_busy = true
	if not _knocked:
		_knocked = true
		sound("hotel_knock", DOOR, -6.0, 1.2)
		await get_tree().create_timer(1.5, false).timeout
		sound("hotel_knock_back", DOOR + Vector3(0, 0, -0.6), -4.0, 0.9)
		_door.prompt = "Open the drawing"
		_busy = false
		return
	_dark.visible = true
	sound("door_open", DOOR, -6.0, 0.8)
	var tween := create_tween()
	tween.tween_property(_dark, "scale:x", 1.0, 0.8).set_trans(Tween.TRANS_SINE)
	await tween.finished
	HauntedBlink.over(self, func() -> void: _step_through(player), 0.5, 0.8)


## Out through the drawing, and in from the other end of the corridor.
func _step_through(player: Player) -> void:
	var room := get_parent() as HauntedChangingRoom
	player.place(room.to_global(Vector3(-22.6, 0.02, 1.25)), -PI / 2.0, 0.0)
	_dark.visible = false
	_dark.scale.x = 0.001
	_knocked = false
	_door.prompt = "Knock on the drawing"
	_busy = false
	if room.door() != null:
		room.door().close()
	Captions.say(self, "There is chalk on your sleeve.")
	fact("haunted_chalk_door")


func _sheet(id: String, size: Vector2, at: Vector3, yaw: float) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load(DRAWINGS % id) as Texture2D
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.roughness = 1.0
	quad.material = paint
	var made := part(quad, at, self)
	made.rotation.y = yaw
	return made
