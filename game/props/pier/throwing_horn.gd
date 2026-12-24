extends Prop
## Leo Pruitt, recorded, from a horn on the roof. He speaks up when somebody comes by, never twice
## the same until he has said it all, and not often.

const CHATTER: Array[String] = ["step_up", "ducks", "rings", "winner", "bottles", "bear", "balloons", "straight", "supper", "striker"]
const NEAR := 7.5
const QUIET := 75.0 # Seconds between remarks, at least.
const GOOD := 10 # Tickets worth a word.

var spoken: Array[String] = []

var _voice: Voice
var _wait := 4.0
var _praised := -1


func _ready() -> void:
	_voice = Voice.add_to(self, Vector3.ZERO, -5.0)
	var watch := Timer.new()
	watch.wait_time = 1.0
	watch.autostart = true
	watch.timeout.connect(_listen)
	add_child(watch)
	FloorManager.when_complete(_meet_pier)


func _meet_pier() -> void:
	var pier := Pier.of(self)
	if pier != null:
		pier.news.connect(_on_news)


func _listen() -> void:
	_wait -= 1.0
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if _wait > 0.0 or player == null or player.station != null or absf(player.global_position.y - global_position.y) > 4.0 \
			or player.global_position.distance_to(global_position) > NEAR:
		return
	var left := CHATTER.filter(func(line: String) -> bool: return line not in spoken)
	if left.is_empty(): # Something other than the last one, to begin again.
		left = CHATTER.filter(func(line: String) -> bool: return line != spoken.back())
		spoken.clear()
	var line := (left[0] if spoken.is_empty() else left.pick_random()) as String
	spoken.append(line)
	_say(line)


func _on_news(what: StringName, about: Dictionary) -> void:
	if what == &"played" and String(about.id) in ["milk_bottles", "ring_toss", "balloon_darts", "shooting_gallery"] and int(about.won) >= GOOD and _wait < QUIET - 25.0:
		_praised = (_praised + 1) % 2
		_wait = QUIET
		await get_tree().create_timer(3.2, false).timeout # After the tickets.
		_say(["won_bell", "won_again"][_praised] as String)


func _say(line: String) -> void:
	_wait = QUIET
	sound("pier_throwing_horn", Vector3.ZERO, -14.0)
	_voice.speak("pier_throwing/" + line)
