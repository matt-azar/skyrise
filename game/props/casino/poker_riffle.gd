class_name CasinoPokerRiffle
extends CasinoPokerCardTable
## The dealing school's desk. The player riffles a pack: left and right thumb in turn, at an
## even pace. Two cards from the same thumb make a clump, and so does hurrying or waiting.

enum Phase { READY, RIFFLE, DONE }

const DROPS := 26 ## One from each thumb in turn, two cards at a time.
const QUICK := 0.07 ## Seconds between thumbs.
const SLOW := 0.42
const SIDE := 0.075
const PACK := 0.016 # Metres, for 52 cards.

var phase := Phase.READY
var drops := 0
var clean := 0
var best := 0
var passed := false

var _left: Node3D
var _right: Node3D
var _middle: MeshInstance3D
var _last := 0 # -1 for the left thumb, 1 for the right.
var _since := 0.0
var _star: MeshInstance3D
var _slate: Label3D
var _loose: Array[HotelPlayingCard] = []


func _ready() -> void:
	_dice.randomize()
	_left = _half(-1)
	_right = _half(1)
	_middle = _pack(Vector3(0, TOP, 0.02))
	for i: int in 6:
		var card := new_card(i * 9, Vector3(0, TOP, 0), 1.0)
		card.visible = false
		_loose.append(card)
	var slate := pivot(Vector3(-0.42, TOP, -0.2))
	slate.rotation = Vector3(-0.35, 0.35, 0)
	rounded(Vector3(0.26, 0.19, 0.014), 0.006, Vector3(0, 0.095, 0), "walnut", slate)
	box(Vector3(0.232, 0.162, 0.004), Vector3(0, 0.095, 0.007), "#1d2b28 r0.9", slate)
	_slate = words("", 0.024, Vector3(0, 0.095, 0.0095), Color("e8ead8"), "hand", slate)
	_star = part(Shapes.prism(_star_shape(), 0.004, Blocks.material("#ffcf5a r0.3 m0.5 g0.6")), Vector3(0.095, 0.15, 0.012), slate)
	sit_down("Practice the riffle", Vector3(1.0, 0.3, 0.6), Vector3(0, 0.82, 0.05), Vector3(0, 1.3, 0.55), Vector3(0, TOP, -0.03), 52.0)
	_station.began.connect(_sit)
	_station.finished.connect(set_process.bind(false))
	_station.pressed.connect(_on_pressed)
	set_process(false)
	remember()
	_square_up()
	_write()


func capture() -> Dictionary:
	return {"best": best, "passed": passed}


func restore(state: Dictionary) -> void:
	best = int(state.get("best", 0))
	passed = bool(state.get("passed", false))
	_write()


## One thumb lets go: -1 is the left and 1 the right.
func drop(thumb: int) -> void:
	if phase != Phase.RIFFLE:
		return
	var even := _since >= QUICK and _since <= SLOW
	if drops > 0:
		clean += 1 if thumb != _last and even else 0
	else:
		clean = 1
	_last = thumb
	_since = 0.0
	drops += 1
	var card := _loose[drops % _loose.size()]
	card.visible = true
	card.position = Vector3(thumb * SIDE, TOP + 0.045, 0.02)
	card.rotation = Vector3(0, 0, PI - thumb * 0.35)
	create_tween().tween_property(card, "transform", Transform3D(Basis(Vector3.FORWARD, PI) * Basis(Vector3.UP, thumb * 0.05), Vector3(thumb * 0.012, TOP + 0.003 + PACK * drops / DROPS, 0.02)), 0.07)
	sound("hotel_card", Vector3(thumb * SIDE, TOP, 0), -15.0, 1.25 + 0.1 * thumb)
	_show_packs(drops)
	if drops >= DROPS:
		_done()


func start() -> void:
	phase = Phase.RIFFLE
	drops = 0
	clean = 0
	_last = 0
	_since = 0.0
	_show_packs(0)
	_station.say_hint("[A] [D] in turn, evenly: left thumb, right thumb")


func _done() -> void:
	phase = Phase.DONE
	var share := roundi(clean * 100.0 / DROPS)
	best = maxi(best, share)
	sound("casino_poker_bridge", Vector3(0, TOP, 0), -5.0)
	for card: HotelPlayingCard in _loose:
		card.visible = false
	var arch := create_tween() # The bridge: the pack bows and falls together.
	arch.tween_property(_middle, "scale", Vector3(1.0, 2.1, 1.0), 0.12)
	arch.tween_property(_middle, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_BOUNCE)
	if share >= 85 and not passed:
		passed = true
		call_out("pass", true)
	elif share >= 85:
		Captions.say(self, "%d percent. That is an even riffle." % share, 3.0)
	elif share >= 55:
		Captions.say(self, "%d percent. Some cards fell in clumps. Go more slowly." % share, 3.0)
	else:
		Captions.say(self, "%d percent. The two halves are not mixed. Take turns with your thumbs." % share, 3.0)
	_write()
	if _station.in_use():
		_station.say_hint("[Space]  Cut the pack and go again")


func _sit() -> void:
	set_process(true)
	if phase == Phase.READY:
		_station.say_hint("[Space]  Cut the pack")


func _on_pressed(event: InputEvent) -> void:
	if phase == Phase.RIFFLE:
		if event.is_action_pressed(&"left"):
			drop(-1)
		elif event.is_action_pressed(&"right"):
			drop(1)
	elif event.is_action_pressed(&"fire"):
		start()


func _process(delta: float) -> void:
	_since += delta


func _half(thumb: int) -> Node3D:
	var half := pivot(Vector3(thumb * SIDE, TOP, 0.02))
	half.rotation.z = -thumb * 0.12
	_pack(Vector3.ZERO, half)
	return half


## A pack with its origin underneath, so that it can be made thinner.
func _pack(at: Vector3, parent: Node3D = self) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.append_from(Shapes.loose(Blocks.box_mesh(Vector3(0.074, PACK, 0.103), "#f3ecd9 r0.7")), 0, Transform3D(Basis.IDENTITY, Vector3(0, PACK / 2.0, 0)))
	tool.set_material(Blocks.material("#f3ecd9 r0.7"))
	var made := part(tool.commit(), at, parent)
	var top := HotelPlayingCard.make(0)
	top.position = Vector3(0, PACK + 0.0004, 0)
	made.add_child(top)
	return made


func _show_packs(done: int) -> void:
	var left := 1.0 - float(done) / DROPS
	for half: Node3D in [_left, _right]:
		half.visible = left > 0.02
		half.scale = Vector3(1, maxf(left * 0.5, 0.02), 1)
	_middle.visible = done > 0
	_middle.scale = Vector3(1, maxf(float(done) / DROPS, 0.02), 1)


func _square_up() -> void:
	_show_packs(DROPS)


func _write() -> void:
	_slate.text = "Lesson one\nThe riffle\n%s" % ("Best: %d%%" % best if best > 0 else "Pass at 85%")
	_star.visible = passed


func _star_shape() -> PackedVector2Array:
	var points := PackedVector2Array()
	for i: int in 10:
		points.append(Vector2.from_angle(TAU * i / 10 + PI / 2.0) * (0.02 if i % 2 == 0 else 0.008))
	return points
