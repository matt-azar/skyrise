extends Prop
## The gift wrapping desk. It wraps whatever is in the player's hands, and
## anything it wraps can be unwrapped again.

const Stock := preload("res://game/props/mall/west15/stock.gd")
const TOP := 0.92
const PAPERS: Array[String] = ["paper_stripes", "paper_dots", "paper_zigzag", "paper_night"]
const PAPER_NAMES: Array[String] = ["Stripes", "Dots", "Zigzag", "Night"]
const RIBBONS: Array[String] = ["#f4ead8 r0.3", "#c01c34 r0.3", "#f0b040 r0.25 m0.4", "#1f8a86 r0.3"]
const RIBBON_NAMES: Array[String] = ["cream", "red", "gold", "teal"]
const TAGS: Array[String] = ["To whoever opens this.", "Do not open until later.", "From everyone at Marlowe's.", "To you. From you.", "You shouldn't have."]

var paper := 0
var ribbon := 1

var _station: PropStation
var _thing: Held
var _spot: Node3D
var _sheet: MeshInstance3D
var _bow: Node3D
var _busy := false


func _ready() -> void:
	_spot = pivot(Vector3(0, TOP + 0.004, 0.05))
	_sheet = part(null, Vector3(0, TOP + 0.002, 0.05))
	_bow = pivot(Vector3(0.52, TOP, -0.2))
	_station = station("Wrap a gift", "", Vector3(1.7, 0.5, 0.6), Vector3(0, 1.15, 0.1), Vector3(0, 1.62, 0.78), Vector3(0, 0.98, 0.02))
	_station.pressed.connect(_pressed)
	_station.began.connect(_begin)
	_station.finished.connect(_give_back)
	_show()


func _process(_delta: float) -> void:
	var held := Hands.carried(self) if not _station.in_use() else null
	_station.prompt = "Wrap the " + held.title.to_lower() if held != null else "Wrap nothing"


func _begin() -> void:
	_busy = false
	_thing = Hands.of(_station.player).give()
	if _thing != null:
		_thing.transform = Transform3D(Basis(Vector3.UP, 0.3), Vector3.ZERO)
		_spot.add_child(_thing)
	_show()


func _give_back() -> void:
	if _thing == null:
		return
	var thing := _thing
	_thing = null
	var player := get_tree().get_first_node_in_group(&"player") as Player if is_inside_tree() else null
	if player != null:
		_spot.remove_child(thing)
		Hands.of(player).take(thing)


func _pressed(event: InputEvent) -> void:
	if _busy:
		return
	if event.is_action_pressed(&"left") or event.is_action_pressed(&"right"):
		paper = wrapi(paper + (1 if event.is_action_pressed(&"right") else -1), 0, PAPERS.size())
		sound("page", Vector3(0, TOP, 0), -8.0, 0.8)
		_show()
	elif event.is_action_pressed(&"forward") or event.is_action_pressed(&"back"):
		ribbon = wrapi(ribbon + (1 if event.is_action_pressed(&"forward") else -1), 0, RIBBONS.size())
		sound("museum_cloth", Vector3(0, TOP, 0), -14.0, 1.5)
		_show()
	elif event.is_action_pressed(&"fire") and _station.is_held():
		_wrap()


func _show() -> void:
	var square := QuadMesh.new()
	square.size = Vector2(0.74, 0.54)
	square.material = Stock.picture(PAPERS[paper])
	_sheet.mesh = square
	_sheet.rotation.x = -PI / 2.0
	for old: Node in _bow.get_children():
		old.queue_free()
	cylinder(0.055, 0.05, Vector3(0, 0.025, 0), RIBBONS[ribbon], _bow)
	cylinder(0.02, 0.054, Vector3(0, 0.026, 0), "#e2bda4 r0.8", _bow)
	_station.say_hint("[A] [D]  %s      [W] [S]  %s ribbon      [Space]  Wrap it" % [PAPER_NAMES[paper], RIBBON_NAMES[ribbon].capitalize()])


func _wrap() -> void:
	_busy = true
	var inside := _thing.size if _thing != null else Vector3(0.16, 0.1, 0.16)
	var size := (inside + Vector3.ONE * 0.03).clamp(Vector3(0.1, 0.07, 0.1), Vector3(0.44, 0.34, 0.36))
	var gift := Held.new(&"mall_gift", "Gift", size)
	var parcel := pivot(Vector3.ZERO, _spot)
	_dress(parcel, size)
	parcel.scale = Vector3(1.5, 0.02, 1.5)
	sound("mall_w15_wrap", Vector3(0, TOP, 0), -4.0)
	_sheet.visible = false
	var tween := create_tween()
	tween.tween_property(parcel, "scale", Vector3(1.06, 1.0, 1.06), 0.9).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(parcel, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK)
	await get_tree().create_timer(2.0, false).timeout
	if not is_inside_tree():
		return
	_sheet.visible = true
	_busy = false
	if not _station.in_use(): # Changed their mind halfway. The thing went back to them.
		parcel.queue_free()
		gift.free()
		return
	_spot.remove_child(parcel)
	parcel.position = Vector3.ZERO
	gift.add_child(parcel)
	var thing := _thing
	_thing = null
	if thing != null:
		_spot.remove_child(thing)
		gift.add_child(thing)
		thing.visible = false
	gift.data = {"inside": thing.title if thing != null else ""}
	if thing != null and thing.id == &"mall_gift":
		gift.title = "Gift within a gift"
	gift.mass = 0.2 + (thing.mass if thing != null else 0.0)
	gift.verb = "Unwrap"
	gift.pose = Transform3D(Basis.from_euler(Vector3(0.25, 0.35, 0)), Vector3(0.13, -0.28 - size.y * 0.4, -0.62))
	gift.on_use = _unwrap.bind(gift, thing)
	var player := _station.player
	_station.leave()
	Hands.of(player).take(gift)
	Captions.say(self, "The tag says: \"%s\"" % TAGS[randi() % TAGS.size()])
	fact("gift_wrap")


static func _unwrap(player: Player, gift: Held, thing: Held) -> void:
	var hands := Hands.of(player)
	hands.give()
	Sounds.play(player, "mall_w15_rip", Vector3(0, 1.4, 0), -6.0, randf_range(0.95, 1.1))
	if thing != null:
		gift.remove_child(thing)
		thing.visible = true
		hands.take(thing)
		Captions.say(player, "A %s. Just what you wanted." % thing.title.to_lower() if thing.id != &"mall_gift" else "Another gift. How thoughtful.")
	else:
		Captions.say(player, "Nothing. Beautifully presented.")
	gift.queue_free()


func _dress(parcel: Node3D, size: Vector3) -> void:
	var wrapping := Stock.picture(PAPERS[paper]).duplicate() as StandardMaterial3D
	wrapping.uv1_triplanar = true
	wrapping.uv1_scale = Vector3.ONE * 4.0
	var shell := BoxMesh.new()
	shell.size = size
	shell.material = wrapping
	part(shell, Vector3(0, size.y / 2.0, 0), parcel)
	var tint := RIBBONS[ribbon]
	box(Vector3(size.x + 0.004, size.y + 0.004, 0.022), Vector3(0, size.y / 2.0, 0), tint, parcel)
	box(Vector3(0.022, size.y + 0.004, size.z + 0.004), Vector3(0, size.y / 2.0, 0), tint, parcel)
	for i: int in 4:
		var hoop := TorusMesh.new()
		hoop.inner_radius = 0.012
		hoop.outer_radius = 0.026
		hoop.material = Blocks.material(tint)
		var loop_part := part(hoop, Vector3(cos(i * PI / 2.0 + 0.6) * 0.022, size.y + 0.018, sin(i * PI / 2.0 + 0.6) * 0.022), parcel)
		loop_part.rotation = Vector3(PI / 2.0, -i * PI / 2.0 - 0.6, 0)
		loop_part.scale = Vector3(1, 0.7, 1)
