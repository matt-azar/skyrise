class_name HospitalWardIvy
extends Prop
## Ivy's count, in pencil on the wall by bed 9. She is counting the floors of the
## building. The bed is made and unmade by turns and the count goes up by one, always
## after the player has looked and then looked away. When she has counted every floor
## there is, she sleeps, and the milk is gone.
##
## The origin is on the wall, at the middle of the numbers.

const START := 11 ## How many are still to count when the player first comes.
const ROW := 8
const SHOWN := 32
const SITS := 5.0 ## Seconds beside the bed before anything is said.
const UNSEEN := 3.0

## The chair beside the bed, by its id's node name.
@export var chair := "WardChairIvy"

var count := 0
var told := false ## She knows which floor this is.

var _words: Label3D
var _hospital: Hospital
var _ward: HospitalWard
var _seat: Seat
var _was_seen := false
var _gone := 0.0
var _sat := 0.0
var _poll: Timer


## How many floors there are to count.
static func every_floor() -> int:
	return Building.stops().size()


func _ready() -> void:
	remember()
	count = every_floor() - START
	_words = words("", 0.05, Vector3(0, 0, 0.004), Color("4a4a50"), "hand")
	_words.modulate.a = 0.82
	_words.line_spacing = -20.0
	handle("Read the count", Vector3(0.7, 0.4, 0.06), Vector3.ZERO, func(_player: Player) -> void:
		Captions.say(self, _said(), 4.5))
	_write()
	_poll = Timer.new()
	_poll.wait_time = 0.5
	_poll.timeout.connect(_watch)
	add_child(_poll)
	FloorManager.when_complete(func() -> void:
		_hospital = Hospital.of(self)
		_ward = HospitalWard.of(self)
		if _hospital == null or _ward == null:
			return
		_ward.ivy = self
		_ward.round_began.connect(func() -> void:
			told = false
			if is_asleep(): # Another night. She starts again, near the end.
				count = every_floor() - START
				_show())
		_seat = get_parent().get_node_or_null(chair + "/Seat1") as Seat
		_show()
		_poll.start())


func capture() -> Variant:
	return {"count": count, "told": told}


func restore(state: Variant) -> void:
	var saved: Dictionary = state if state is Dictionary else {}
	count = clampi(int(saved.get("count", count)), 1, every_floor())
	told = bool(saved.get("told", false))
	_show()


func is_asleep() -> bool:
	return count >= every_floor()


func _said() -> String:
	if is_asleep():
		return "%d. She got to the end. Let her sleep." % count
	if told:
		return "%d so far. She goes faster since you sat with her." % count
	return "%d so far. The pencil is still warm." % count


## Twice a second while the floor is here.
func _watch() -> void:
	_notice_company()
	if is_asleep():
		return
	var at := global_position
	if _hospital.is_watched(at) or _hospital.is_watched(_bed_at()):
		if _near() < 8.0:
			_was_seen = true
		_gone = 0.0
		return
	_gone += _poll.wait_time
	if _was_seen and _gone >= UNSEEN:
		_was_seen = false
		step()


## One more floor, and the bed the other way.
func step() -> void:
	count = mini(count + (2 if told else 1), every_floor())
	_show()
	if is_asleep():
		sound("hospital_ward_thanks", Vector3.ZERO, -20.0, 0.75)
		_hospital.remark("Bed 9 is asleep. She got to %d." % count)
		_hospital.tell(&"ward_ivy_sleeps")


func _show() -> void:
	_write()
	if _ward == null or not _ward.beds.has(9):
		return
	_ward.beds[9].dress(is_asleep() or count % 2 == 0)
	for stand: Node in get_parent().find_children("WardStand9", "HospitalWardStand", false, false):
		(stand as HospitalWardStand).drink(is_asleep())


func _write() -> void:
	var lines := PackedStringArray()
	var line := ""
	var first := maxi(1, (ceili(count / float(ROW)) - SHOWN / ROW) * ROW + 1)
	for number: int in range(first, count + 1):
		line += str(number) + ("   " if number % ROW else "")
		if number % ROW == 0 or number == count:
			lines.append(line)
			line = ""
	if is_asleep():
		lines.append("that is all of them")
	_words.text = "\n".join(lines)
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_words.position.x = -0.33


func _notice_company() -> void:
	if _seat == null or _seat.sitter == null:
		_sat = 0.0
		return
	if _sat > SITS:
		return
	_sat += _poll.wait_time
	if _sat > SITS:
		told = true
		_ward.did(9)


func _bed_at() -> Vector3:
	return _ward.beds[9].global_position + Vector3(0, 0.75, 0) if _ward.beds.has(9) else global_position


func _near() -> float:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	return player.global_position.distance_to(global_position) if player != null else INF
