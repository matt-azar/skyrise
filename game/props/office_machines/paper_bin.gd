class_name PaperBin
extends Prop
## A waste bin that takes what the player carries, and counts crumpled paper
## thrown in from a distance.

const GROUP := &"paper_bins"
const INSIDE := 0.125
const RIM := 0.32
const SHOWN := 7

## Throws in a row without a miss, anywhere.
static var streak := 0

## Balls in it now, and thrown in ever.
var inside := 0
var total := 0

var _handle: Interactable
var _balls: Node3D


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	_balls = pivot(Vector3.ZERO)
	_handle = handle("", Vector3(0.3, 0.36, 0.3), Vector3(0, 0.18, 0), _use)
	OfficeItems.watch_hands(self, _describe)


func capture() -> Variant:
	return [inside, total]


func restore(state: Variant) -> void:
	inside = int(state[0])
	total = int(state[1])
	_pile()
	_describe(Hands.carried(self))


func holds(point: Vector3) -> bool:
	var local := to_local(point)
	return local.y > 0.0 and local.y < RIM - 0.03 and Vector2(local.x, local.z).length() < INSIDE


func catch(ball: RigidBody3D, distance: float) -> void:
	ball.queue_free()
	inside += 1
	total += 1
	streak += 1
	_pile()
	sound("paper_bin", Vector3(0, 0.2, 0), -4.0, randf_range(0.94, 1.06))
	var said := "In, from %.1f m. That makes %d." % [distance, total]
	if streak > 1:
		said = "%d in a row, from %.1f m. That makes %d." % [streak, distance, total]
	Captions.say(self, said, 3.0)
	fact("office.paper_bin")
	_describe(Hands.carried(self))


func _use(player: Player) -> void:
	var hands := Hands.of(player)
	if hands.item != null:
		sound("paper_bin", Vector3(0, 0.2, 0), -8.0, 0.8)
		if hands.item is PaperBall:
			inside += 1
			_pile()
		hands.discard()
	elif inside > 0:
		inside = 0
		_pile()
		sound("paper_crumple", Vector3(0, 0.2, 0), -6.0, 0.7)
		Captions.say(self, "Empty again. %d thrown in so far." % total, 3.0)
	_describe(hands.item)


func _describe(held: Held) -> void:
	_handle.enabled = held != null or inside > 0
	_handle.prompt = "Throw away " + held.title.to_lower() if held != null else "Empty the bin"


func _pile() -> void:
	for old: Node in _balls.get_children():
		old.queue_free()
	for i: int in mini(inside, SHOWN):
		var angle := i * 2.4
		var out := 0.06 if i % 4 != 3 else 0.0
		OfficeItems.add(_balls, PaperBall.mesh(i % 3), OfficeItems.at(sin(angle) * out, 0.05 + 0.034 * i, cos(angle) * out, angle))
