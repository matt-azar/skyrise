class_name LullBoothMasters
extends Prop
## The club's master discs. The ten that anyone asks for stand by themselves on the middle
## shelf: leaf through them, read the sleeves, and take one to the turntable.

const SHELF := Vector3(0, 1.254, 0.0)
const GAP := 0.046
const WIDE := 0.27
const SHOWN := Vector3(0, 1.45, 0.46)
const PAPERS: Array[String] = ["#a98a5c r0.92", "#b89a6a r0.92", "#c2a97c r0.9", "#7f8a80 r0.9", "#a5583f r0.9"]

var chosen := 0

var _all: Array = []
var _sleeves: Array[Node3D] = []
var _station: PropStation
var _put: Interactable
var _sheet: SubViewport
var _front: MeshInstance3D
var _drawn := -1
var _look := 0.0


static func every() -> Array:
	return Building.read_json("res://data/jazz_club/booth.json").masters


## A master as a disc, for the machines. See LullBooth.
static func disc_of(master: Dictionary) -> Dictionary:
	var mix := []
	for level: Array in master.mix:
		mix.append([0.0, String(level[0]), float(level[1])])
	return {"id": int(master.id), "title": master.title, "tune": master.tune, "takes": {}, "mix": mix, "from": 0.0, "to": 0.0}


func _ready() -> void:
	_all = every()
	for i: int in _all.size():
		var sleeve := pivot(_home(i))
		box(Vector3(0.006, WIDE, WIDE), Vector3.ZERO, PAPERS[i * 3 % PAPERS.size()], sleeve)
		box(Vector3(0.0065, 0.16, 0.001), Vector3(0, 0, WIDE / 2.0 + 0.0005), "#e8dcbc r0.85", sleeve)
		var disc := cylinder(0.127, 0.002, Vector3(0.0, 0.012, 0.0), "#0d0c0e r0.2", sleeve)
		disc.rotation.z = PI / 2.0
		_sleeves.append(sleeve)
	_sheet = SubViewport.new()
	_sheet.size = Vector2i(800, 800)
	_sheet.disable_3d = true
	_sheet.render_target_update_mode = SubViewport.UPDATE_DISABLED
	SecondView.start_dark(_sheet)
	add_child(_sheet)
	var paper := StandardMaterial3D.new()
	paper.roughness = 0.9
	paper.albedo_texture = _sheet.get_texture()
	paper.emission_enabled = true
	paper.emission_texture = _sheet.get_texture()
	paper.emission_energy_multiplier = 0.1
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * WIDE
	quad.material = paper
	_front = part(quad, Vector3.ZERO, _sleeves[0])
	_front.visible = false
	_station = station("Leaf through the masters", "", Vector3(0.5, 0.34, 0.1), SHELF + Vector3(0, 0.17, 0.16), Vector3(0, 1.52, 0.94), Vector3(0, 1.44, 0.4))
	_station.field_of_view = 50.0
	_station.began.connect(func() -> void: _choose(chosen))
	_station.finished.connect(func() -> void: _arrange(-1))
	_station.pressed.connect(_on_pressed)
	_put = handle("Put it back on the shelf", Vector3(1.6, 1.4, 0.1), Vector3(0, 1.3, 0.22), _put_back)
	for i: int in 3:
		words(["1931 TO 1939", "ASK C. VANE", "SINCE 1940"][i], 0.0155, Vector3((i - 1) * 0.555, 0.862, 0.1745), Color("241b18"), "deco")
	_offer()


func _home(i: int) -> Vector3:
	return SHELF + Vector3((i - (_all.size() - 1) / 2.0) * GAP, WIDE / 2.0 + 0.001, 0.02)


func _put_back(player: Player) -> void:
	var held := LullBooth.of_held(Hands.of(player).item)
	if int(held.get("id", 0)) > 100:
		Hands.of(player).discard()
		sound("jazz_booth_sleeve", SHELF, -8.0, 0.9)
	_offer()


func _process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 0.3
		_offer()


func _offer() -> void:
	var held := LullBooth.of_held(Hands.carried(self)) if get_tree().get_first_node_in_group(&"player") != null else {}
	var bringing := int(held.get("id", 0)) > 100
	_put.enabled = bringing
	_put.collision_layer = Interactable.LAYER if bringing else 0


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"right"):
		_choose(chosen + 1)
	elif event.is_action_pressed(&"left"):
		_choose(chosen - 1)
	elif event.is_action_pressed(&"fire"):
		take(chosen, _station.player)


func take(which: int, player: Player) -> void:
	var master: Dictionary = _all[which]
	if LullBooth.is_out(self, int(master.id)):
		Captions.say(self, "This sleeve is empty.")
		return
	_station.leave()
	Hands.of(player).take(LullBooth.held(self, disc_of(master)))
	sound("jazz_booth_sleeve", SHELF, -8.0)
	_arrange(-1)


func _choose(which: int) -> void:
	chosen = posmod(which, _all.size())
	sound("page", SHOWN, -10.0, 0.85)
	_station.say_hint("[A] [D]  Leaf through   [Space]  Take this one   %d of %d" % [chosen + 1, _all.size()])
	if _drawn != chosen:
		_drawn = chosen
		for old: Node in _sheet.get_children():
			old.queue_free()
		_sheet.add_child(_page(_all[chosen]))
		_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	_arrange(chosen)


## Slides one sleeve out to the reader and the rest back.
func _arrange(out: int) -> void:
	if not is_inside_tree():
		return
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	_front.visible = out >= 0
	if out >= 0:
		_front.reparent(_sleeves[out], false)
		_front.transform = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0.0036, 0, 0))
	for i: int in _sleeves.size():
		tween.tween_property(_sleeves[i], "position", SHOWN if i == out else _home(i), 0.3)
		tween.tween_property(_sleeves[i], "rotation", Vector3(-0.0, -PI / 2.0, 0) if i == out else Vector3.ZERO, 0.3)


func _page(master: Dictionary) -> DocumentPage:
	var lines: Array = master.sleeve
	return DocumentPage.new({"style": "typed", "size": [WIDE, WIDE], "paper": "bfa273", "ink": "2a1f16", "accent": "3a2418", "pages": [[
		{"small": "THE LULL, 44TH FLOOR", "center": true, "points": 26}, {"line": true}, {"gap": 10},
		{"title": lines[0], "center": true, "points": 54}, {"text": lines[1], "center": true, "points": 32}, {"gap": 26},
		{"hand": lines[2], "points": 54, "color": "22336e"}, {"hand": lines[3], "points": 54, "color": "22336e"},
	]]}, 0)
