class_name FreightAisle
extends Prop
## Aisle 12, which is longer than the building. It runs along -X from its mouth.
## The bays repeat every 20 m, and the bulbs come on only around the player, so
## they can be moved back by 20 m without seeing it, while the bay numbers go on.
## After a few rounds the real end is there.

const LONG := 63.0
const ROUND := 20.0 # As long as eight bays and four bulbs.
const ROUNDS := 4
const TURN_BACK := 46.0
const BULBS := 12
const BULB_STEP := 5.0
const LIT := 9.5
const WIDE := 2.9
const TALL := 2.5
const VEILS := 5

@export var bay := 2.5

var rounds := 0

var _player: Player
var _bulbs: Array[MeshInstance3D] = []
var _on: Array[bool] = []
var _lamps: Array[OmniLight3D] = []
var _signs: Array[Label3D] = []
var _veils: Array[MeshInstance3D] = []
var _end: Node3D
var _end_lamp: OmniLight3D
var _shown: FreightFound
var _hum: AudioStreamPlayer3D
var _away: Dictionary[Hands.Dropped, float] = {} # Where dropped things would be if nothing repeated.
var _inside := false


func _ready() -> void:
	for i: int in BULBS:
		var at := Vector3(-3.0 - i * BULB_STEP, TALL - 0.24, 0)
		cylinder(0.004, 0.16, at + Vector3(0, 0.14, 0), "#1e1c1b r0.6").gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		_bulbs.append(ball(0.035, at, "#5a5140 r0.3"))
		_on.append(false)
	for i: int in 4:
		var light := lamp(Vector3.ZERO, Color("ffd9a0"), 0.0, 5.5)
		light.omni_attenuation = 1.2
		_lamps.append(light)
	for i: int in int((LONG - 3.0) / bay):
		var sign_at := pivot(Vector3(-1.5 - i * bay - bay / 2.0, 2.16, -0.86))
		box(Vector3(0.2, 0.09, 0.006), Vector3.ZERO, "#cfc6a8 r0.7", sign_at)
		var label := words("", 0.05, Vector3(0, 0, 0.005), Color("2b2a26"), "sign", sign_at)
		label.visibility_range_end = 9.0
		_signs.append(label)
	for i: int in VEILS * 2:
		var veil := MeshInstance3D.new()
		var sheet := QuadMesh.new()
		sheet.size = Vector2(WIDE + 0.4, TALL + 0.4)
		veil.mesh = sheet
		var dark := StandardMaterial3D.new()
		dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dark.albedo_color = Color(0.002, 0.002, 0.002, 0.0)
		dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dark.cull_mode = BaseMaterial3D.CULL_DISABLED
		dark.disable_fog = true
		veil.material_override = dark
		veil.rotation.y = PI / 2.0
		veil.position = Vector3(-30, TALL / 2.0, 0)
		veil.visible = false
		add_child(veil)
		_veils.append(veil)
	_end = pivot(Vector3(-LONG, 0, 0))
	_end_lamp = lamp(Vector3(0.55, 1.25, -0.35), Color("ffcf8a"), 1.6, 5.0, _end)
	_hum = loop("loop_freight_aisle", Vector3(-20, 1.5, 0), -14.0, 60.0)
	_number()
	_show_end(false)
	FloorManager.when_complete(_find_player)


func _find_player() -> void:
	_player = get_tree().get_first_node_in_group(&"player") as Player


## How far in the player is, in meters from the mouth.
func depth() -> float:
	return -to_local(_player.global_position).x


## How far in the bay numbers say the player is.
func told_depth() -> float:
	return depth() + rounds * ROUND


func _process(_delta: float) -> void:
	if _player == null:
		return
	var eye := get_viewport().get_camera_3d()
	var at := to_local(eye.global_position if eye != null else _player.global_position)
	var inside := at.x < 3.0 and at.x > -LONG - 1.0 and absf(at.z) < WIDE
	if inside != _inside:
		_inside = inside
		if inside:
			_hum.play()
		else:
			_hum.stop()
			_leave()
	if not inside:
		return
	if rounds < ROUNDS and -at.x > TURN_BACK and depth() > TURN_BACK - 1.0:
		_go_round()
		at.x += ROUND
	_light(-at.x, true)
	_veil(at.x)
	_hum.position.x = at.x


func _go_round() -> void:
	rounds += 1
	_note_dropped()
	_player.carry(global_basis * Vector3(ROUND, 0, 0))
	for thing: Hands.Dropped in _away:
		if is_instance_valid(thing):
			_place(thing)
	_number()
	_light(depth(), false)
	if rounds == ROUNDS:
		_show_end(true)


## Out in the open again, everything is as long as it should be.
func _leave() -> void:
	if rounds > 0:
		rounds = 0
		for thing: Hands.Dropped in _away:
			if is_instance_valid(thing):
				_place(thing)
		_away.clear()
		_number()
		_show_end(false)
	for i: int in BULBS:
		_set_bulb(i, false, false)
	for light: OmniLight3D in _lamps:
		light.light_energy = 0.0
	for veil: MeshInstance3D in _veils:
		veil.visible = false


func _note_dropped() -> void:
	for thing: Hands.Dropped in FreightFloor.of(self).dropped():
		var at := to_local(thing.global_position)
		if at.x < 0.0 and absf(at.z) < WIDE and not _away.has(thing):
			_away[thing] = at.x - (rounds - 1) * ROUND


## Moves a dropped thing to where it should seem to lie, or out of sight.
func _place(thing: Hands.Dropped) -> void:
	var at := to_local(thing.global_position)
	at.x = _away[thing] + rounds * ROUND
	var seen := at.x < -1.0 and at.x > -LONG
	thing.visible = seen
	thing.freeze = true
	thing.process_mode = Node.PROCESS_MODE_INHERIT if seen else Node.PROCESS_MODE_DISABLED
	if seen:
		thing.global_position = to_global(at)


func _number() -> void:
	for i: int in _signs.size():
		_signs[i].text = "12-%03d" % (i + 1 + int(rounds * ROUND / bay))


## Bulbs come on near the player, and go off behind.
func _light(deep: float, clicks: bool) -> void:
	var power := Basement.of(self).power()
	var next := 0
	for i: int in BULBS:
		var away := absf(3.0 + i * BULB_STEP - deep)
		var on := power and away < LIT
		_set_bulb(i, on, clicks)
		if on and next < _lamps.size():
			_lamps[next].position = _bulbs[i].position + Vector3(0, -0.1, 0)
			_lamps[next].light_energy = 0.95 * smoothstep(LIT, LIT - 2.5, away)
			next += 1
	for i: int in range(next, _lamps.size()):
		_lamps[i].light_energy = 0.0


func _set_bulb(i: int, on: bool, clicks: bool) -> void:
	if _on[i] == on:
		return
	_on[i] = on
	_bulbs[i].material_override = Blocks.material("#ffe0a8 r0.3 g3") if on else null
	if clicks:
		sound("freight_relay", _bulbs[i].position, -14.0 if on else -20.0, randf_range(0.95, 1.05))


## Sheets of dark ahead and behind hide what repeats.
func _veil(x: float) -> void:
	var ahead := 1.0
	if rounds == ROUNDS:
		ahead = clampf((LONG + x - 12.0) / 10.0, 0.0, 1.0)
	var behind := clampf((-x - 14.0) / 6.0, 0.0, 1.0)
	for i: int in _veils.size():
		var forward := i < VEILS
		var far := 9.0 + (i % VEILS) * 1.5
		var veil := _veils[i]
		var strength := ahead if forward else behind
		var at := x - far if forward else x + far
		veil.visible = strength > 0.0 and at < -0.5 and at > -LONG + 0.05
		veil.position.x = at
		(veil.material_override as StandardMaterial3D).albedo_color.a = strength * (0.32 if i % VEILS < VEILS - 1 else 1.0)


func _show_end(now: bool) -> void:
	_end.visible = now
	_end_lamp.visible = now
	if now:
		_lay_out()
	elif _shown != null:
		_shown.queue_free()
		_shown = null


## At the end is a tray for what was found today: the last thing the player put
## down anywhere on this floor, or else only its tag.
func _lay_out() -> void:
	_shown = FreightFound.new()
	_end.add_child(_shown)
	_shown.position = Vector3(0.38, 0.78, 0.3)
	_shown.rotation.y = PI / 2.0
	for thing: Hands.Dropped in _reversed(FreightFloor.of(self).dropped()):
		if thing.visible and thing.global_position.distance_to(_player.global_position) < 16.0:
			continue
		var item := thing.item
		thing.remove_child(item)
		thing.queue_free()
		_away.erase(thing)
		_shown.lay(item, FreightFinds.minutes_ago(2))
		return
	_shown.lay(null, FreightFinds.minutes_ago(0))


func _reversed(list: Array[Hands.Dropped]) -> Array[Hands.Dropped]:
	var made := list.duplicate()
	made.reverse()
	return made


## What was found today: a thing on a tray, with its tag.
class FreightFound extends Prop:
	var item: Held

	func lay(new_item: Held, time: String) -> void:
		collision_layer = 0
		item = new_item
		box(Vector3(0.46, 0.015, 0.34), Vector3(0, 0.008, 0), "#6d7467 r0.5 m0.3")
		var tag := {"title": item.title if item != null else "One visitor", "number": "0000", "place": "B3, on the floor" if item != null else "Aisle 12, bay 056",
				"date": "%s, %s" % [FreightFinds.today(), time], "note": "Put down for a moment." if item != null else "Not claimed yet."}
		var paper := FreightGoods.tag_paper(tag)
		paper.transform = Transform3D(Basis(Vector3.RIGHT, -0.9), Vector3(0.0, 0.075, 0.235))
		add_child(paper)
		if item != null:
			item.transform = Transform3D(Basis(Vector3.UP, 0.2), Vector3(0, 0.018, -0.03))
			if item.has_node(^"Tag"):
				(item.get_node(^"Tag") as Node3D).visible = false
			add_child(item)
		var hold := handle("Take " + FreightGoods.called(item) if item != null else "Read the tag", Vector3(0.6, 0.4, 0.5), Vector3(0, 0.2, 0.05), func(_player: Player) -> void: pass)
		hold.used.connect(func(player: Player) -> void:
			if item == null:
				Captions.say(self, FreightFinds.one_line(tag))
				return
			if item.has_node(^"Tag"):
				(item.get_node(^"Tag") as Node3D).visible = true
			Hands.of(player).take(item)
			Captions.say(self, "%s. Found: %s. %s." % [tag.title, tag.place, tag.date])
			item = null
			tag.title = "One visitor"
			tag.place = "Aisle 12, bay 056"
			tag.note = "Not claimed yet."
			hold.prompt = "Read the tag")
