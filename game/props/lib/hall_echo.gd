class_name LibHallEcho
extends Prop
## A brass star in the gallery's floor. What is said on it goes the length of the room
## and comes back. Now and then a little more comes back than went.

const ASK: Array[String] = ["Clap once", "Whisper hello", "Ask who is there", "Say nothing"]
const FAR := Vector3(34, 2.0, -6) ## The far end of the room.
const STAY := 1.4 ## Off the star after this many meters.

var tries := 0

var _asking := false
var _busy := false


func _ready() -> void:
	remember()
	handle("Try the echo", Vector3(0.9, 0.12, 0.9), Vector3(0, 0.04, 0), func(_player: Player) -> void: _ask())
	set_process(false)


func capture() -> Variant:
	return tries


func restore(state: Variant) -> void:
	tries = int(state)


func _ask() -> void:
	if _busy or _asking:
		return
	_asking = true
	Captions.offer(self, ASK)
	set_process(true)


func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null or player.global_position.distance_to(global_position) > STAY:
		_stop_asking()


func _stop_asking() -> void:
	_asking = false
	set_process(false)
	Captions.offer(self, [])


func _unhandled_input(event: InputEvent) -> void:
	if _asking:
		var picked := Captions.picked(event)
		if picked >= 0 and picked < ASK.size():
			get_viewport().set_input_as_handled()
			_stop_asking()
			call_out(picked)


func call_out(what: int) -> void:
	if _busy:
		return
	_busy = true
	tries += 1
	var here := Vector3(0, 1.5, 0)
	match what:
		0:
			sound("lib_hall_clap", here, -4.0)
			await _wait(0.55)
			for i: int in 3:
				sound("lib_hall_clap", FAR * (1.0 - i * 0.3), -10.0 - i * 6.0, 0.97 - i * 0.02)
				await _wait(0.42)
		1, 2:
			var id := "lib_hall/hello" if what == 1 else "lib_hall/who"
			_speak(id, here, -4.0)
			Captions.say(self, "“%s”" % Voice.text_of(id), 1.8)
			await _wait(1.1 if what == 1 else 1.7)
			for i: int in 3:
				_speak(id, FAR * (1.0 - i * 0.3), -8.0 - i * 5.0)
				await _wait(0.62)
		3:
			await _wait(2.6)
	# Every third time somebody has the last word.
	if tries % 3 == 0:
		await _wait(1.5)
		_speak("lib_hall/again" if what == 1 else ("lib_hall/reading" if what == 2 else "lib_hall/thanks"), FAR * 0.8, -9.0)
	_busy = false


func _speak(id: String, at: Vector3, volume_db: float) -> void:
	var path := Voice.RECORDINGS + id + ".ogg"
	if not is_inside_tree() or not ResourceLoader.exists(path):
		return
	Sounds.set_up()
	var speaker := AudioStreamPlayer3D.new()
	speaker.stream = load(path) as AudioStream
	speaker.bus = Sounds.ROOM_BUS
	speaker.volume_db = volume_db
	speaker.unit_size = 9.0
	speaker.max_distance = 60.0
	speaker.position = at
	speaker.finished.connect(speaker.queue_free)
	add_child(speaker)
	speaker.play()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
