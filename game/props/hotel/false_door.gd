extends Prop
## A guest room's door with only sky behind it. It does not open. Knock, and
## sometimes something knocks back, as many times as you did.

@export var number := "2408"

## How often each one answers.
const MANNERS: Dictionary[String, float] = {"2408": 0.3, "2409": 0.75, "2410": 0.45}

var knocks := 0 # Since the last pause.
var heard := 0
var answering := false

var _glow: MeshInstance3D
var _eye: MeshInstance3D
var _pause: Timer


func _ready() -> void:
	remember()
	lathe([Vector2(0, 0), Vector2(0.012, 0), Vector2(0.012, 0.03), Vector2(0.03, 0.045), Vector2(0.03, 0.06), Vector2(0, 0.068)], Vector3(-0.42, 1.06, 0.03), "hotel_gold").rotation.x = PI / 2.0
	_eye = cylinder(0.009, 0.006, Vector3(0, 1.5, 0.026), "#ffd9a0 g1.2")
	_eye.rotation.x = PI / 2.0
	_glow = box(Vector3(0.93, 0.008, 0.006), Vector3(0, 0.014, 0.022), "#ffcf90 g1.4")
	_pause = Timer.new()
	_pause.one_shot = true
	_pause.wait_time = 1.7
	_pause.timeout.connect(_answer)
	add_child(_pause)
	handle("Knock", Vector3(0.7, 1.2, 0.06), Vector3(0.12, 1.35, 0.04), _on_knock)
	handle("Try the door", Vector3(0.2, 0.34, 0.1), Vector3(-0.4, 1.06, 0.06), func(_player: Player) -> void:
		sound("hotel_rattle", Vector3(-0.4, 1.05, 0), -8.0))


func capture() -> Variant:
	return heard


func restore(state: Variant) -> void:
	heard = int(state)


func _on_knock(_player: Player) -> void:
	if answering:
		return
	knocks += 1
	sound("hotel_knock", Vector3(0, 1.4, 0), -6.0, randf_range(0.96, 1.04))
	_pause.start()


func _answer() -> void:
	var count := mini(knocks, 7)
	knocks = 0
	if randf() > float(MANNERS.get(number, 0.4)):
		return
	answering = true
	# Somebody comes to the door.
	_glow.scale.x = 0.55
	_eye.hide()
	await get_tree().create_timer(randf_range(0.9, 2.2), false).timeout
	for i: int in count:
		sound("hotel_knock_back", Vector3(0, 1.3, -0.1), -9.0, randf_range(0.97, 1.03))
		await get_tree().create_timer(0.42, false).timeout
	await get_tree().create_timer(2.5, false).timeout
	_glow.scale.x = 1.0
	_eye.show()
	heard += 1
	answering = false
	fact("hotel_false_door_" + number)
