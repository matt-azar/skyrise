extends Prop
## Dolores's ticket booth. Its machine gives rider's cards, the big card at its side
## shows how the player is doing, and a full one gets 25 tickets and a keepsake.

const REWARD := 25
const HATCH := Vector3(0, 1.28, 0.85)

var is_paid := false

var _hatch: Interactable
var _machine: Interactable
var _globe: Node3D
var _globe_handle: Interactable
var _board: PierStoryCardSheet
var _taking := false


func _ready() -> void:
	remember()
	var angle := deg_to_rad(22.5)
	var ring := PackedVector3Array()
	for k: int in 8:
		ring.append(Vector3(sin(angle + k * TAU / 8.0), 0, cos(angle + k * TAU / 8.0)) * 1.2 + Vector3(0, 2.33, 0))
	PierBulbs.along(self, ring, 0.16, Color("ffb860"), 2.0, 0.02, true)
	var art := BowlingAssembly.new()
	for k: int in 8:
		var turn := k * 45.0
		var way := Basis(Vector3.UP, deg_to_rad(turn))
		if k in [0, 2, 6]:
			art.box(Vector3(0.7, 0.17, 0.02), way * Vector3(0, 2.05, 0.885), "#2a3752 r0.8", Vector3(0, turn, 0))
			art.text("TICKETS", 0.15, way * Vector3(0, 2.045, 0.897), "#e2d2aa r0.8", "deco", Vector3(0, turn, 0))
	art.box(Vector3(0.3, 0.025, 0.004), Vector3(0.2, 1.165, 0.857), "#a8503f r0.8")
	art.text("RIDER'S CARDS", 0.024, Vector3(0.2, 1.165, 0.8595), "#e2d2aa r0.8", "sign")
	part(art.build(), Vector3.ZERO)
	# The big card hangs on the side toward the elevator.
	var side := pivot(Vector3.ZERO)
	side.rotation.y = -PI / 4.0
	rounded(Vector3(0.52, 0.82, 0.02), 0.008, Vector3(0, 1.62, 0.875), "#5f4429 r0.8", side)
	_board = PierStoryCardSheet.new(0.76)
	_board.position = Vector3(0, 1.62, 0.887)
	side.add_child(_board)
	handle("Read the big card", Vector3(0.5, 0.8, 0.05), Vector3(0, 1.62, 0.9), func(_player: Player) -> void: _count_up(), side)
	_machine = handle("Take a rider's card", Vector3(0.26, 0.24, 0.24), Vector3(0.2, 1.09, 0.86), _take_card)
	_hatch = handle("Knock on the glass", Vector3(0.36, 0.7, 0.05), Vector3(0.13, 1.66, 0.86), _at_window)
	_globe = pivot(Vector3(-0.22, 0.995, 0.87))
	part(PierStoryGlobe.shape(), Vector3.ZERO, _globe)
	ball(0.042, Vector3(0, 0.074, 0), "#cfe4ea r0.03 a0.14", _globe)
	_globe_handle = handle("Take the snow globe", Vector3(0.12, 0.15, 0.12), Vector3(0, 0.07, 0), func(player: Player) -> void:
		Hands.of(player).take(PierStoryGlobe.new())
		sound("clink", _globe.position, -12.0), _globe)
	_show()
	var pier := Pier.of(self)
	if pier != null:
		pier.changed.connect(_show)
		pier.restored.connect(_show)
	FloorManager.when_complete(_show)


func capture() -> Variant:
	return is_paid


func restore(state: Variant) -> void:
	is_paid = bool(state)
	_show()


func is_full() -> bool:
	return PierStoryCardSheet.ridden(self).size() >= Pier.CARD.size()


func _show() -> void:
	_hatch.prompt = "Show your full card" if is_full() and not is_paid else "Knock on the glass"
	_globe.visible = is_paid
	PierStoryModels.allow(_globe_handle, is_paid)


func _count_up() -> void:
	var count := PierStoryCardSheet.ridden(self).size()
	var left := Pier.CARD.size() - count
	Captions.say(self, "Every box punched. The window wants to see it." if left == 0 and not is_paid else "Every box punched, and paid." if left == 0
			else "Not one ride yet. Ten to go." if count == 0 else "%d ridden, %d to go." % [count, left])


func _take_card(player: Player) -> void:
	if _taking:
		return
	_taking = true
	sound("pier_tickets", Vector3(0.2, 1.08, 0.86), -6.0)
	var slip := box(Vector3(0.085, 0.001, 0.15), Vector3(0.2, 1.074, 0.79), "#dfcda0 r0.9")
	var tween := create_tween()
	tween.tween_property(slip, "position:z", 0.92, 0.45)
	await tween.finished
	slip.queue_free()
	_taking = false
	if is_instance_valid(player):
		Hands.of(player).take(PierStoryCard.new())
		fact("pier_card")


func _at_window(player: Player) -> void:
	if not is_full() or is_paid:
		sound("office80_glass_tap", HATCH, -4.0, 0.9)
		return
	is_paid = true
	sound("pier_punch", HATCH, -2.0)
	sound("pier_bell", HATCH, -8.0)
	_show()
	Pier.pay(self, "rider_card", REWARD)
	Captions.say(self, "%d tickets come under the glass, and a snow globe with them." % REWARD, 5.0)
	Hands.of(player).take(PierStoryGlobe.new())
	fact("pier_card_full")
