class_name GymCardMachine
extends Prop
## Makes membership cards. It shows the player as a shape in its little window,
## takes the picture, presses the number in and drops the card.

const WINDOW := Vector3(-0.08, 1.6, 0.088)
const SLOT := Vector3(0.18, 1.1, 0.13)
const NUMBER := "0065" # One after hers.
const POSES: Array[String] = ["Straight ahead", "Profile", "Ready to swim", "Moved"]
const SIZE := Vector2(0.092, 0.058)

var pose := 0

var _station: PropStation
var _picture: MeshInstance3D
var _says: Label3D
var _flash: MeshInstance3D
var _light: OmniLight3D
var _card: Node3D
var _take_handle: Interactable
var _busy := false


func _ready() -> void:
	remember()
	var made := BowlingAssembly.new()
	made.text("MEMBERSHIP CARDS", 0.055, Vector3(0, 1.89, 0.0875), GymClub.WHITE, "round")
	made.rounded(Vector3(0.3, 0.32, 0.006), 0.003, WINDOW + Vector3(0, 0, -0.002), GymReception.CHROME)
	made.box(Vector3(0.27, 0.29, 0.002), WINDOW + Vector3(0, 0, 0.002), GymClub.SKY)
	made.cylinder(0.034, 0.03, Vector3(0.18, 1.69, 0.095), GymReception.CHROME, Vector3(90, 0, 0))
	made.cylinder(0.025, 0.008, Vector3(0.18, 1.69, 0.111), "#0c1018 r0.08", Vector3(90, 0, 0))
	made.text("LOOK HERE", 0.022, Vector3(0.18, 1.64, 0.0875), GymClub.YELLOW, "bold")
	made.text("STAND STILL. OR DON'T.", 0.026, Vector3(-0.05, 1.31, 0.0815), GymClub.INK, "bold")
	made.text("CARD", 0.022, Vector3(0.18, 1.185, 0.0815), GymClub.INK, "bold")
	made.rounded(Vector3(0.09, 0.04, 0.03), 0.012, Vector3(-0.18, 1.015, 0.2), GymClub.ORANGE)
	made.text("PUSH", 0.02, Vector3(-0.18, 1.0365, 0.2), GymClub.WHITE, "bold", Vector3(-90, 0, 0))
	part(made.build(), Vector3.ZERO)
	_flash = rounded(Vector3(0.13, 0.06, 0.012), 0.005, Vector3(0.18, 1.5, 0.09), "#dfe8ee r0.2")
	_light = lamp(Vector3(0.1, 1.6, 0.5), Color("eaf2ff"), 0.0, 3.5)
	_picture = part(ArrayMesh.new(), WINDOW + Vector3(0, -0.13, 0.0045))
	_says = words("", 0.024, Vector3(-0.08, 1.415, 0.0875), Color("f2b632"), "bold")
	_card = pivot(SLOT)
	_card.hide()
	_station = station("Get a membership card", "", Vector3(0.74, 1.1, 0.5), Vector3(0, 1.42, 0.02), Vector3(0, 1.56, 0.82), Vector3(0, 1.5, 0))
	_station.began.connect(func() -> void:
		_station.say_hint("[A] [D]  Pose      [Space]  Take the picture      [Esc]  Step back"))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if _busy:
			return
		if event.is_action_pressed(&"right"):
			_strike(pose + 1)
		elif event.is_action_pressed(&"left"):
			_strike(pose - 1)
		elif event.is_action_pressed(&"fire") and _station.is_held():
			if _card.visible:
				var player := _station.player
				_station.leave()
				_take(player)
			else:
				take_picture())
	_take_handle = handle("Take your card", Vector3(0.22, 0.12, 0.14), SLOT + Vector3(0, 0.0, 0.1), _take)
	_take_handle.enabled = false
	_strike(0)


func capture() -> Variant:
	return pose


func restore(state: Variant) -> void:
	_strike(int(state))


func _strike(to: int) -> void:
	pose = posmod(to, POSES.size())
	var shape := BowlingAssembly.new()
	shape.prism(_outline(0.26), 0.001, Vector3.ZERO, GymClub.INK)
	_picture.mesh = shape.build()
	_says.text = POSES[pose]
	if _station.in_use():
		sound("click", WINDOW, -14.0, 1.2)


func _outline(high: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for point: Vector2 in GymReception.bust(pose):
		points.append(point * high)
	return points


func take_picture() -> void:
	_busy = true
	_says.text = "3"
	for i: int in 3:
		_says.text = str(3 - i)
		sound("beep", WINDOW, -18.0, 0.9)
		await get_tree().create_timer(0.55, false).timeout
	sound("camera_flash", WINDOW, -4.0)
	_flash.material_override = Blocks.paint("#ffffff r0.2 g8")
	_light.light_energy = 5.0
	var fade := create_tween()
	fade.tween_property(_light, "light_energy", 0.0, 0.35)
	await get_tree().create_timer(0.14, false).timeout
	_flash.material_override = null
	_says.text = "Lovely"
	await get_tree().create_timer(0.7, false).timeout
	_says.text = "Pressing " + NUMBER
	sound("gym_reception_emboss", SLOT, -3.0)
	await get_tree().create_timer(1.35, false).timeout
	Facts.put("gym.member", pose)
	GymClub.tell(self, &"member", {"number": NUMBER})
	for old: Node in _card.get_children():
		old.queue_free()
	part(_card_mesh(), Vector3.ZERO, _card)
	_card.show()
	_card.position = SLOT + Vector3(0, 0.052, -0.05)
	_card.rotation.x = 0.0
	create_tween().tween_property(_card, "position", SLOT + Vector3(0, 0.052, 0.045), 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_says.text = "Welcome"
	_take_handle.enabled = true
	_busy = false
	_station.say_hint("[Space]  Take your card      [Esc]  Step back")


func _take(player: Player) -> void:
	if not _card.visible:
		return
	_card.hide()
	_take_handle.enabled = false
	_strike(pose)
	var held := Held.new(&"gym_card", "Membership card", Vector3(SIZE.x, 0.004, SIZE.y))
	held.pose = Transform3D(Basis(Vector3.RIGHT, 1.2), Vector3(0.06, -0.085, -0.24))
	part(_card_mesh(), Vector3(0, 0.002, 0), held)
	held.verb = "Read"
	held.on_use = func(by: Player) -> void: Captions.say(by, "No. 0065. Good for as long as the club is.")
	sound("card", SLOT, -8.0)
	fact("gym_card")
	Hands.of(player).take(held)


## Lying flat, with its top toward -Z.
func _card_mesh() -> Mesh:
	var made := BowlingAssembly.new()
	var flat := Vector3(-90, 0, 0)
	made.rounded(Vector3(SIZE.x, 0.0014, SIZE.y), 0.0006, Vector3.ZERO, GymClub.COBALT)
	for i: int in 3:
		made.box(Vector3(SIZE.x - 0.001, 0.0002, 0.0028), Vector3(0, 0.0008, 0.0165 + i * 0.0036), [GymClub.SKY, GymClub.YELLOW, GymClub.ORANGE][i])
	made.text("LAPWING", 0.0115, Vector3(-0.012, 0.0009, -0.0205), GymClub.WHITE, "round", flat)
	made.text("ATHLETIC CLUB", 0.0054, Vector3(-0.012, 0.0009, -0.0135), GymClub.YELLOW, "bold", flat)
	made.box(Vector3(0.024, 0.0002, 0.031), Vector3(0.0305, 0.0008, -0.009), GymClub.WHITE)
	made.prism(_outline(0.0265), 0.0002, Vector3(0.0305, 0.001, 0.0055), GymClub.INK, flat)
	made.text(NUMBER, 0.0135, Vector3(-0.0245, 0.0014, 0.0022), "#d9dde0 r0.25 m0.4", "typed", flat)
	made.text("MEMBER", 0.0045, Vector3(0.0, 0.0009, 0.0022), GymClub.WHITE, "bold", flat)
	made.text("SINCE TONIGHT", 0.0045, Vector3(-0.022, 0.0009, 0.0108), GymClub.WHITE, "bold", flat)
	return made.build()
