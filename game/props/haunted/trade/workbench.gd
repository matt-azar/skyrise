class_name HauntedWorkbench
extends Prop
## Where the coffins are made. Plane the lid, then nail it: three blows to a nail.
## Finished ones are taken away, and there is always another. When the player is
## elsewhere, planing can now and then be heard from here.

const PLANE := "res://art/models/hand_plane_no4/hand_plane_no4.gltf"
const HAMMER := "res://art/models/cross_pein_hammer/cross_pein_hammer.gltf"
const TOP := 0.89
const STROKES := 6
const NAILS := 6
const BLOWS := 3
const HEARD_FROM: Array[String] = ["chapel", "kitchen", "pantry"]
const HAMMER_HOME := Vector3(0.75, TOP + 0.02, 0.27)

var strokes := 0
var blows := 0
var finished := 0

var _lid: Node3D
var _plane: Node3D
var _hammer: Node3D
var _nails: Array[Node3D] = []
var _smooth: MeshInstance3D
var _tally: Label3D
var _plane_handle: Interactable
var _nail_handle: Interactable
var _work: AudioStreamPlayer3D
var _busy := false
var _rest := 120.0


func _ready() -> void:
	remember()
	_lid = pivot(Vector3(-0.08, TOP, -0.03))
	var outline := PackedVector2Array([Vector2(-0.84, -0.13), Vector2(-0.4, -0.26), Vector2(0.84, -0.14), Vector2(0.84, 0.14), Vector2(-0.4, 0.26), Vector2(-0.84, 0.13)])
	part(HauntedShapes.prism(outline, 0.026, Blocks.material("#9a7850 r0.95")), Vector3(0, 0.014, 0), _lid).rotation.x = -PI / 2.0
	var inner := PackedVector2Array()
	for point: Vector2 in outline:
		inner.append(point * 0.96)
	_smooth = part(HauntedShapes.prism(inner, 0.002, Blocks.material("#d0aa74 r0.45")), Vector3(0, 0.028, 0), _lid)
	_smooth.rotation.x = -PI / 2.0
	for i: int in NAILS:
		var nail := pivot(Vector3(-0.66 + (i / 2) * 0.62, 0.05, (0.13 if i % 2 else -0.13)), _lid)
		cylinder(0.0025, 0.05, Vector3(0, -0.022, 0), "haunted_iron", nail)
		cylinder(0.007, 0.004, Vector3(0, 0.004, 0), "haunted_iron", nail)
		_nails.append(nail)
	_plane = _tool(PLANE, Vector3(-0.6, TOP + 0.03, -0.03))
	_plane.rotation.y = PI
	_hammer = _tool(HAMMER, HAMMER_HOME)
	_hammer.rotation = Vector3(PI / 2.0, 0, 0.5)
	_plane_handle = handle("Plane the lid", Vector3(1.2, 0.2, 0.45), Vector3(-0.25, TOP + 0.12, 0), func(_by: Player) -> void: plane())
	_nail_handle = handle("Drive a nail", Vector3(0.45, 0.2, 0.6), Vector3(0.72, TOP + 0.12, 0.08), func(_by: Player) -> void: hammer())
	_tally = words("", 0.07, Vector3(0.45, 1.33, -0.36), Color("e8e4d8"), "hand")
	_work = loop("loop_haunted_trade_planing", Vector3(0, 1.0, 0), -18.0, 18.0)
	var watch := Timer.new()
	watch.wait_time = 1.0
	watch.autostart = true
	watch.timeout.connect(_listen)
	add_child(watch)
	HauntedHouse.behind_back(self, 6.0, Vector3(0, 1.0, 0), _take_away)
	_show()


func _tool(path: String, at: Vector3) -> Node3D:
	var made := (load(path) as PackedScene).instantiate() as Node3D
	made.position = at
	add_child(made)
	Blocks.light_from_probes(made)
	return made


func is_done() -> bool:
	return strokes >= STROKES and blows >= NAILS * BLOWS


func plane() -> void:
	if _busy or strokes >= STROKES:
		return
	_busy = true
	sound("haunted_trade_plane", Vector3(0, 1.0, 0), -6.0, randf_range(0.92, 1.06))
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_plane, ^"position:x", 0.45, 0.75)
	tween.tween_callback(func() -> void:
		strokes += 1
		_show()
		var house := HauntedHouse.of(self)
		if house != null:
			house.tell(&"shavings"))
	tween.tween_property(_plane, ^"position:x", -0.6, 0.5)
	tween.tween_callback(func() -> void: _busy = false)


func hammer() -> void:
	if _busy or blows >= NAILS * BLOWS:
		return
	if strokes < STROKES:
		Captions.say(self, "Plane the lid first.")
		return
	_busy = true
	var nail := _nails[blows / BLOWS]
	var over := _lid.position + nail.position + Vector3(0.02, 0.05, 0.13)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_hammer, ^"position", over + Vector3(0, 0.16, 0.03), 0.22)
	tween.parallel().tween_property(_hammer, ^"rotation", Vector3(-0.5, PI / 2.0, 0), 0.22)
	tween.tween_property(_hammer, ^"position", over, 0.09)
	tween.tween_callback(func() -> void:
		sound("haunted_trade_nail_%d" % (blows % BLOWS), nail.position + _lid.position, -4.0, randf_range(0.97, 1.03))
		blows += 1
		_show()
		if is_done():
			finished += 1
			_show()
			Captions.say(self, "The lid is finished."))
	tween.tween_property(_hammer, ^"position", HAMMER_HOME, 0.35)
	tween.parallel().tween_property(_hammer, ^"rotation", Vector3(PI / 2.0, 0, 0.5), 0.35)
	tween.tween_callback(func() -> void: _busy = false)


func _take_away() -> void:
	if is_done() and not _busy:
		strokes = 0
		blows = 0
		_show()


func _listen() -> void:
	var house := HauntedHouse.of(self)
	if house == null or house.player() == null:
		return
	var away := house.distance(global_position)
	_rest -= 1.0
	if _work.playing and (_rest <= 0.0 or away >= 17.0 or not house.player_place() in HEARD_FROM):
		_work.stop()
		_rest = randf_range(240.0, 480.0)
	elif not _work.playing and _rest <= 0.0 and away < 17.0 and house.player_place() in HEARD_FROM and not house.is_at_peace():
		_work.play()
		_rest = 14.0


func _show() -> void:
	_smooth.visible = strokes > 0
	_smooth.transparency = 1.0 - strokes / float(STROKES)
	_plane_handle.prompt = "Plane the lid" if strokes < STROKES else "The lid is planed"
	_plane_handle.enabled = strokes < STROKES
	for i: int in NAILS:
		_nails[i].visible = strokes >= STROKES
		_nails[i].position.y = 0.068 - 0.0135 * clampi(blows - i * BLOWS, 0, BLOWS)
	_nail_handle.prompt = "Drive a nail" if blows % BLOWS == 0 else "Hit the nail"
	var marks := ""
	for i: int in 23 + finished:
		marks += "|" + (" " if i % 5 == 4 else "")
	_tally.text = marks


func capture() -> Variant:
	return [strokes, blows, finished]


func restore(state: Variant) -> void:
	strokes = int(state[0])
	blows = int(state[1])
	finished = int(state[2])
	_show()
