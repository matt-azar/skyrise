class_name DinerHopCooler
extends Prop
## A chest of bottles in ice water, with an opener on its front.

const SODAS: Array[Dictionary] = [
	{"id": "cola", "name": "Comet Cola", "drink": "#2a100a r0.1 a0.92", "paint": "#c4202b", "taste": "So cold it hurts a little."},
	{"id": "orange", "name": "Halley’s Orange", "drink": "#f08a1c r0.1 a0.85", "paint": "#f1e7d0", "taste": "It tastes the way orange looks."},
	{"id": "lime", "name": "Tail o’ Lime", "drink": "#8fc850 r0.1 a0.8", "paint": "#2f7a4a", "taste": "Your tongue is green now."},
]
const SIPS := 5
const OPENER := Vector3(0.36, 0.66, 0.33)
const WATER := 0.66

var is_open := false

var _lid: Node3D
var _lid_handle: Interactable
var _rows: Array[Interactable] = []
var _opener: Interactable
var _inside: Array[GeometryInstance3D] = [] # Drawn only while the lid is up
var _tween: Tween


func _ready() -> void:
	remember()
	for i: int in SODAS.size():
		var x := (i - 1) * 0.27
		var many := MultiMeshInstance3D.new()
		many.multimesh = MultiMesh.new()
		many.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		many.multimesh.mesh = _bottle(SODAS[i], true, 1.0)
		many.multimesh.instance_count = 6
		many.visibility_range_end = 6.0
		many.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		add_child(many)
		_inside.append(many)
		for j: int in 6:
			var turn := Basis.from_euler(Vector3(0.09 * sin(j * 2.1 + i), j * 1.3, 0.09 * cos(j * 1.7 + i)))
			many.multimesh.set_instance_transform(j, Transform3D(turn, Vector3(x + (j % 2 - 0.5) * 0.1, 0.515, 0.13 - 0.13 * (j / 2))))
		var row := handle("", Vector3(0.24, 0.16, 0.42), Vector3(x, 0.75, 0), _take.bind(i))
		_rows.append(row)
	var ice := BowlingAssembly.new()
	for i: int in 40:
		ice.rounded(Vector3.ONE * 0.034, 0.008, Vector3(0.38 * sin(i * 2.4), WATER - 0.002, 0.19 * cos(i * 3.7)), "#e4f2f6 r0.08", Vector3(i * 40.0, i * 25.0, i * 60.0))
	var cubes := part(ice.build(), Vector3.ZERO)
	cubes.visibility_range_end = 6.0
	_inside.append(cubes)
	_lid = pivot(Vector3(0, 0.86, -0.29))
	var lid := BowlingAssembly.new()
	lid.rounded(Vector3(0.98, 0.05, 0.6), 0.02, Vector3(0, 0.025, 0.29), "#c4202b r0.28")
	lid.tube([Vector3(-0.12, 0.03, 0.6), Vector3(-0.12, 0.03, 0.63), Vector3(0.12, 0.03, 0.63), Vector3(0.12, 0.03, 0.6)], 0.008, "chrome")
	part(lid.build(), Vector3.ZERO, _lid)
	_lid_handle = handle("Lift the lid", Vector3(0.98, 0.12, 0.62), Vector3(0, 0.03, 0.3), func(_player: Player) -> void: _open(not is_open), _lid)
	_opener = handle("Open a bottle", Vector3(0.14, 0.16, 0.1), OPENER, _uncap)
	words("Ice cold", 0.16, Vector3(-0.1, 0.5, 0.306), Color("f1e7d0"), "script").visibility_range_end = 10.0
	_show()


func _open(now: bool) -> void:
	is_open = now
	sound("diner_hop_lid", Vector3(0, 0.86, 0), -8.0, 1.0 if now else 0.85)
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_lid, "rotation:x", -1.35 if is_open else 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(_show)
	_show()


func _show() -> void:
	_lid_handle.prompt = "Shut the lid" if is_open else "Lift the lid"
	for thing: GeometryInstance3D in _inside:
		thing.visible = is_open or _lid.rotation.x < -0.02
	for i: int in SODAS.size():
		DinerHopStand.enable(_rows[i], "Take a " + String(SODAS[i].name) if is_open else "")


func _take(player: Player, i: int) -> void:
	sound("diner_hop_bottle", Vector3(0, 0.7, 0), -7.0)
	Hands.of(player).take(bottle(i))


func _uncap(player: Player) -> void:
	var item := Hands.of(player).item
	if item == null or not String(item.id).begins_with("soda:") or not item.data.get("capped", false):
		Captions.say(self, "It's for bottles.", 2.0)
		return
	item.data["capped"] = false
	sound("diner_hop_uncap", OPENER, -3.0)
	_dress(item)
	Hands.of(player).describe()


static func bottle(i: int) -> Held:
	var item := Held.new(StringName("soda:" + String(SODAS[i].id)), SODAS[i].name, Vector3(0.065, 0.2, 0.065))
	item.pose = Transform3D(Basis.from_euler(Vector3(0.12, 0, 0.1)), Vector3(0.19, -0.33, -0.44))
	item.data = {"kind": i, "capped": true, "left": SIPS}
	item.on_use = _drink.bind(item)
	_dress(item)
	return item


static func _dress(item: Held) -> void:
	for old: Node in item.get_children():
		old.free()
	var node := MeshInstance3D.new()
	node.mesh = _bottle(SODAS[int(item.data.kind)], bool(item.data.capped), float(item.data.left) / SIPS)
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	item.add_child(node)
	item.verb = "Drink" if int(item.data.left) > 0 else ""


static func _drink(player: Player, item: Held) -> void:
	if item.data.capped:
		Captions.say(player, "The cap is on. There is an opener on the cooler.", 3.0)
		return
	if int(item.data.left) <= 0:
		return
	if int(item.data.left) == SIPS:
		Captions.say(player, SODAS[int(item.data.kind)].taste, 3.0)
	item.data.left = int(item.data.left) - 1
	Sounds.play(player.camera, "diner_sip", Vector3(0, -0.1, -0.3), -10.0)
	if int(item.data.left) == 0:
		item.id = &"empty:bottle"
		item.title = "Empty bottle"
		item.on_use = Callable()
	_dress(item)
	Hands.of(player).describe()


static func _bottle(about: Dictionary, capped: bool, full: float) -> Mesh:
	var made := BowlingAssembly.new()
	if full > 0.0: # The drink fills as much of the bottle as is left.
		var top := lerpf(0.012, 0.165, full)
		var inside: Array[Vector2] = [Vector2(0, 0.007)]
		for point: Vector2 in [Vector2(0.025, 0.008), Vector2(0.026, 0.05), Vector2(0.022, 0.085), Vector2(0.024, 0.105), Vector2(0.011, 0.15), Vector2(0.0095, 0.17)]:
			if point.y < top:
				inside.append(point)
		inside.append(Vector2(inside[-1].x, top))
		inside.append(Vector2(0, top + 0.0005))
		made.lathe(inside, Vector3.ZERO, String(about.drink), Vector3.ZERO, 11)
	made.lathe([Vector2(0, 0), Vector2(0.028, 0.001), Vector2(0.03, 0.006), Vector2(0.03, 0.05), Vector2(0.0255, 0.085), Vector2(0.0275, 0.105), Vector2(0.014, 0.15), Vector2(0.0125, 0.185), Vector2(0.0145, 0.187), Vector2(0.0145, 0.194), Vector2(0.012, 0.196)], Vector3.ZERO, "#cfe6dc r0.05 a0.28", Vector3.ZERO, 12)
	made.lathe([Vector2(0.0302, 0.018), Vector2(0.0304, 0.019), Vector2(0.0304, 0.047), Vector2(0.0302, 0.048)], Vector3.ZERO, String(about.paint) + " r0.5", Vector3.ZERO, 12)
	if capped:
		made.lathe([Vector2(0.0165, 0.186), Vector2(0.0155, 0.198), Vector2(0, 0.2)], Vector3.ZERO, String(about.paint) + " r0.3", Vector3.ZERO, 11)
	return made.build()


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	is_open = bool(state)
	_lid.rotation.x = -1.35 if is_open else 0.0
	_show()
