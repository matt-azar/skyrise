class_name HotelCloche
extends Prop
## A plate under a silver cover. What waits below is `contents`: "empty",
## "soup", "main", "dessert", "doll", "card" or "bell".

signal eaten

const PLATE := 0.014
const ASIDE := Vector3(-0.27, 0.0, -0.09)
const BITES := 4
const LINES: Dictionary[String, Array] = {
	"empty": ["Nothing. The plate is warm."],
	"soup": ["Clear soup. It is still hot.", "", "", "You don't remember asking for it. It is what you would have asked for."],
	"main": ["Roast beef, cut the way you like it.", "Still hot.", "", "Every plate should end like that."],
	"dessert": ["Lemon custard under burnt sugar.", "", "", "You could sit here for some time."],
	"doll": ["One bite. It was very good.", ],
	"card": ["A card, in a neat hand: \"Not yet.\""],
	"bell": ["A small silver bell."],
}

@export var contents := "empty"
## Fresh food made by a table, rather than set out in the floor's data.
@export var hot := true

var is_open := false
var bites := 0

var _dome: Node3D
var _cover: Interactable
var _food: Node3D
var _eat: Interactable
var _pieces: Array[Node3D] = []
var _steam: MeshInstance3D
var _soup: MeshInstance3D


func _ready() -> void:
	_food = pivot(Vector3(0, PLATE, 0))
	call("_make_" + contents)
	_eat = handle("", Vector3(0.22, 0.09, 0.22), Vector3(0, 0.05, 0), _on_eat)
	_eat.enabled = false
	_eat.collision_layer = 0
	_dome = pivot(Vector3(0, 0.004, 0))
	lathe([Vector2(0.128, 0), Vector2(0.131, 0.004), Vector2(0.122, 0.012), Vector2(0.118, 0.05), Vector2(0.096, 0.09), Vector2(0.055, 0.114), Vector2(0.016, 0.122), Vector2(0.007, 0.128), Vector2(0.008, 0.135), Vector2(0.016, 0.142), Vector2(0.014, 0.154), Vector2(0, 0.158)], Vector3.ZERO, "#d4d2cc r0.16 m1", _dome)
	_cover = handle("Lift the cover", Vector3(0.24, 0.17, 0.24), Vector3(0, 0.08, 0), func(_player: Player) -> void: set_open(not is_open), _dome)
	Blocks.light_from_probes(self)


func set_open(now: bool) -> void:
	is_open = now
	_cover.prompt = "Put the cover back" if now else "Lift the cover"
	sound("hotel_silver", Vector3(0, 0.1, 0), -10.0, 1.0 if now else 0.85)
	var to := ASIDE if now else Vector3(0, 0.004, 0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_dome, "position", Vector3(to.x * 0.4, 0.2, to.z * 0.4), 0.3)
	tween.tween_property(_dome, "position", to, 0.35)
	_show_food()
	if now and contents in ["empty", "card"]:
		Captions.say(self, LINES[contents][0])


func has_food() -> bool:
	return bites < _bites() and contents in ["soup", "main", "dessert", "doll"]


## Clears the plate, as if somebody had eaten while nobody was looking.
func clear() -> void:
	bites = _bites()
	_show_food()


func _bites() -> int:
	return 1 if contents == "doll" else BITES


func _show_food() -> void:
	var left := 1.0 - float(bites) / _bites()
	for i: int in _pieces.size():
		_pieces[i].visible = i < ceili(left * _pieces.size())
	if _soup != null:
		_soup.position.y = 0.006 + 0.012 * left
		_soup.scale = Vector3.ONE * (0.72 + 0.28 * left)
		_soup.visible = left > 0.0
	if _steam != null:
		_steam.visible = is_open and left > 0.2
	var usable := is_open and (has_food() or contents == "bell")
	_eat.enabled = usable
	_eat.collision_layer = Interactable.LAYER if usable else 0
	_eat.prompt = "Ring the bell" if contents == "bell" else ("Have the small dinner" if contents == "doll" else "Eat")


func _on_eat(player: Player) -> void:
	if contents == "bell":
		sound("order_bell", Vector3(0, 0.05, 0), -8.0, 1.5)
		var hotel := Hotel.of(self)
		if hotel != null:
			hotel.tell(&"dining_bell")
		return
	if not has_food():
		return
	var line: String = LINES[contents][mini(bites, LINES[contents].size() - 1)]
	bites += 1
	Sounds.play(player.camera, "slurp" if contents == "soup" else "bite", Vector3(0, -0.1, -0.3), -16.0, 0.9)
	sound("hotel_clink", Vector3.ZERO, -22.0, 1.2)
	if not line.is_empty():
		Captions.say(self, line)
	_show_food()
	if not has_food():
		eaten.emit()


# --- What is on the plate


func _make_empty() -> void:
	pass


func _make_soup() -> void:
	lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.085, 0.03), Vector2(0.105, 0.034), Vector2(0.105, 0.037), Vector2(0.082, 0.034), Vector2(0.05, 0.006), Vector2(0, 0.006)], Vector3.ZERO, "hotel_china", _food)
	_soup = cylinder(0.076, 0.004, Vector3(0, 0.018, 0), "#b9701c r0.08", _food)
	for i: int in 6:
		ball(0.005, Vector3(cos(i * 2.4) * 0.045, 0.002, sin(i * 2.4) * 0.04), "#5c8a34 r0.6" if i % 2 == 0 else "#d8742c r0.5", _soup).scale.y = 0.5
	_make_steam()


func _make_main() -> void:
	for i: int in 3:
		var slice := pivot(Vector3(-0.025 + i * 0.017, 0.006 + i * 0.005, 0.03 - i * 0.012), _food)
		slice.rotation = Vector3(0.12, i * 0.25, 0.1)
		rounded(Vector3(0.085, 0.012, 0.06), 0.006, Vector3.ZERO, "#5a2c1a r0.6", slice)
		rounded(Vector3(0.076, 0.0125, 0.052), 0.005, Vector3(0, 0.0006, 0), "#a8504a r0.45", slice)
		_pieces.append(slice)
	for i: int in 3:
		var potato := ball(0.017, Vector3(0.05 + (i % 2) * 0.022, 0.014, -0.045 + i * 0.03), "#d9a848 r0.6", _food)
		potato.scale = Vector3(1.2, 0.85, 1)
		_pieces.append(potato)
	for i: int in 7:
		var bean := cylinder(0.0032, 0.07, Vector3(-0.05 + i * 0.004, 0.006 + (i % 3) * 0.005, -0.05 + i * 0.005), "#4f7f2e r0.5", _food)
		bean.rotation = Vector3(0, i * 0.11, PI / 2.0)
		_pieces.append(bean)
	cylinder(0.055, 0.002, Vector3(-0.01, 0.002, 0.015), "#4a2412 r0.15", _food)
	_pieces.reverse()
	_make_steam()


func _make_dessert() -> void:
	lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.052, 0.034), Vector2(0.049, 0.034), Vector2(0.044, 0.006), Vector2(0, 0.006)], Vector3.ZERO, "hotel_china", _food)
	_soup = cylinder(0.047, 0.006, Vector3(0, 0.018, 0), "#c8862a r0.12", _food)
	for i: int in 3:
		var berry := ball(0.008, Vector3(0.07, 0.008, -0.015 + i * 0.016), "#a01828 r0.35", _food)
		_pieces.append(berry)


func _make_doll() -> void:
	lathe([Vector2(0, 0), Vector2(0.014, 0), Vector2(0.022, 0.003), Vector2(0.022, 0.0036), Vector2(0, 0.0015)], Vector3.ZERO, "hotel_china", _food)
	var roast := rounded(Vector3(0.011, 0.005, 0.008), 0.0024, Vector3(-0.003, 0.005, 0.002), "#6a3018 r0.5", _food)
	_pieces.append(roast)
	for i: int in 6:
		_pieces.append(ball(0.0017, Vector3(0.007 + (i % 2) * 0.003, 0.0035, -0.005 + i * 0.002), "#5c9a34 r0.5", _food))
	for i: int in 2:
		_pieces.append(ball(0.003, Vector3(-0.008 + i * 0.006, 0.0045, -0.008), "#e0b050 r0.6", _food))
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.0012, 0.0006, 0.026), Vector3(side * 0.028, 0.0006, 0), "chrome", _food)
	lathe([Vector2(0, 0), Vector2(0.005, 0), Vector2(0.0008, 0.0012), Vector2(0.0008, 0.011), Vector2(0.005, 0.017), Vector2(0.0045, 0.026)], Vector3(0.026, 0, -0.022), "#cfe0de r0.06 a0.4", _food)


func _make_card() -> void:
	var card := box(Vector3(0.085, 0.0012, 0.05), Vector3(0, 0.004, 0), "#f2ead6 r0.9", _food)
	card.rotation.y = 0.15
	words("Not yet.", 0.02, Vector3(0, 0.0012, 0), Color("25304a"), "script", card).rotation.x = -PI / 2.0


func _make_bell() -> void:
	lathe([Vector2(0.03, 0), Vector2(0.032, 0.003), Vector2(0.024, 0.014), Vector2(0.02, 0.034), Vector2(0.01, 0.044), Vector2(0.004, 0.048), Vector2(0.005, 0.07), Vector2(0.009, 0.08), Vector2(0, 0.088)], Vector3(0, 0.002, 0), "#d4d2cc r0.16 m1", _food)


func _make_steam() -> void:
	if not hot:
		return
	_steam = MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(0.15, 0.26)
	var material := ShaderMaterial.new()
	material.shader = load("res://game/props/hotel/dining_steam.gdshader")
	sheet.material = material
	_steam.mesh = sheet
	_steam.position.y = 0.15
	_steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_steam.visible = false
	_food.add_child(_steam)
