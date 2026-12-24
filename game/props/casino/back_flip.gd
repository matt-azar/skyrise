class_name CasinoBackFlip
extends Prop
## Cards on rings in a small easel: the photo file of known cheats, or the book of tricks.
## A cheat the player has caught is stamped.

const SIZE := Vector2(0.46, 0.345)
const MIDDLE := Vector3(0, 0.215, 0.02)
const LEAN := -0.42
const CHEATS: Array[String] = ["daub", "late", "palm", "load"]

@export var sheet := "file"
@export var pages := 7
@export var title := "Known faces"

var page := 0

var _station: PropStation
var _easel: Node3D
var _card: MeshInstance3D
var _under: MeshInstance3D
var _stamp: Label3D
var _busy := false


func _ready() -> void:
	remember()
	_easel = pivot(MIDDLE)
	_easel.rotation.x = LEAN
	var art := BowlingAssembly.new()
	art.rounded(Vector3(SIZE.x + 0.05, SIZE.y + 0.05, 0.014), 0.005, Vector3(0, 0, -0.016), "#2a1a12 r0.3")
	art.rounded(Vector3(SIZE.x + 0.05, 0.02, 0.05), 0.005, Vector3(0, -SIZE.y / 2.0 - 0.025, 0.006), "#2a1a12 r0.3")
	art.box(Vector3(SIZE.x - 0.01, SIZE.y - 0.01, 0.008), Vector3(0.002, -0.003, -0.006), "#d9cdae r0.8") # The rest of the cards
	for side: float in [-1.0, 1.0]:
		var ring: Array[Vector3] = []
		for i: int in 11:
			ring.append(Vector3(side * 0.14, SIZE.y / 2.0 + 0.004 + sin(TAU * i / 10.0) * 0.02, cos(TAU * i / 10.0) * 0.018 - 0.004))
		art.tube(ring, 0.0025, "#d9a441 r0.35 m0.6", 6)
	part(art.build(), Vector3.ZERO, _easel)
	box(Vector3(0.05, 0.36, 0.014), Vector3(0, 0.17, -0.13), "#2a1a12 r0.3").rotation.x = 0.32
	_under = part(null, Vector3(0, 0, 0.0005), _easel)
	_card = part(null, Vector3.ZERO, _easel)
	_stamp = words("CAUGHT", 0.062, Vector3(0.09, -0.075, 0.004), Color(0.75, 0.16, 0.12, 0.85), "bold", _easel)
	_stamp.rotation.z = 0.2
	_station = station("Read \"%s\"" % title, "[A] [D]  Turn the cards      [Esc]  Step away", Vector3(0.54, 0.46, 0.3), Vector3(0, 0.22, 0.02), MIDDLE + Vector3(0, sin(-LEAN), cos(LEAN)) * 0.5, MIDDLE)
	_station.field_of_view = 50.0
	_station.event_name = &"item_read"
	_station.began.connect(_show)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"right"):
			turn(1)
		elif event.is_action_pressed(&"left"):
			turn(-1))
	FloorManager.when_complete(_show)
	_show()


func capture() -> Variant:
	return page


func restore(state: Variant) -> void:
	page = clampi(int(state), 0, pages - 1)
	_show()


## The card in front goes up over the rings, or comes back down.
func turn(step: int) -> void:
	if _busy:
		return
	var next := posmod(page + step, pages)
	_busy = true
	sound("page", MIDDLE, -8.0, randf_range(0.95, 1.05))
	_stamp.hide()
	var top := page if step > 0 else next
	_under.mesh = _picture(next if step > 0 else page)
	_card.mesh = _picture(top)
	var tween := create_tween()
	tween.tween_method(func(part_: float) -> void:
		var up := part_ if step > 0 else 1.0 - part_
		# Turns about its upper edge.
		_card.transform = Transform3D(Basis.IDENTITY, Vector3(0, SIZE.y / 2.0, 0.002)) * Transform3D(Basis(Vector3.RIGHT, up * -2.6), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, -SIZE.y / 2.0, 0))
		_card.visible = up < 0.92, 0.0, 1.0, 0.38).set_trans(Tween.TRANS_SINE)
	await tween.finished
	page = next
	_busy = false
	_show()


func _show() -> void:
	if _busy:
		return
	_under.mesh = null
	_card.mesh = _picture(page)
	_card.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.002))
	_card.show()
	var caught: Array = Casino.book(self, "back").get("caught", [])
	_stamp.visible = sheet == "file" and page < CHEATS.size() and CHEATS[page] in caught


func _picture(index: int) -> Mesh:
	return CasinoBackPaper.picture(sheet, 4, 2, index, SIZE)
