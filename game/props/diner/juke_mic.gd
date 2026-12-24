class_name DinerJukeMic
extends Prop
## The microphone at the front of the bandstand. Count the band in, and there is a band.

const HINT := "[1] - [4]  Speak      [Space]  Tap it"
const HEAD := Vector3(0, 1.47, 0)
const SOUND := DinerJukeRecords.SOUND
const LINES: Array[String] = ["One, two, three, four!", "This one's slow. Grab somebody.", "This goes out to Ivy.", "Is anybody out there?"]
const SONGS: Array[String] = ["comet_hop", "one_more_song", "last_space", ""]

var _head: Node3D
var _busy_until := 0
var _box: DinerJukeBox


func _ready() -> void:
	_make_head()
	# The singer stands at -Z and looks out over the floor.
	var place := station("Step up to the microphone", HINT, Vector3(0.34, 0.6, 0.34), Vector3(0, 1.35, 0), Vector3(0, 1.62, -0.42), Vector3(0, 1.36, 2.2))
	place.began.connect(func() -> void: Captions.offer(self, LINES))
	place.finished.connect(func() -> void: Captions.offer(self, []))
	place.pressed.connect(_on_pressed)
	FloorManager.when_complete(func() -> void: _box = DinerJukeBox.of(self))


func speak(line: int) -> void:
	if Time.get_ticks_msec() < _busy_until:
		return
	_busy_until = Time.get_ticks_msec() + 2600
	Captions.say(self, LINES[line], 2.0)
	sound(SOUND + "mic", HEAD + Vector3(0, 0, 0.6), -12.0)
	if _box != null and not SONGS[line].is_empty():
		_box.play_now(DinerJukeRecords.find(SONGS[line]))
	elif SONGS[line].is_empty():
		get_tree().create_timer(2.2).timeout.connect(func() -> void:
			if is_inside_tree():
				sound(SOUND + "clap", Vector3(0.5, 1.0, 5.0), -8.0, 0.96)
				Captions.say(self, "Somebody claps. Once.", 2.4))


func _on_pressed(event: InputEvent) -> void:
	var line := Captions.picked(event)
	if line >= 0 and line < LINES.size():
		speak(line)
	elif event.is_action_pressed(&"fire"):
		sound(SOUND + "mic", HEAD, -8.0, 0.7)
		var tween := create_tween()
		tween.tween_property(_head, ^"rotation:x", 0.26, 0.05)
		tween.tween_property(_head, ^"rotation:x", 0.2, 0.25)


## A slotted chrome shell round a dark grille.
func _make_head() -> void:
	_head = pivot(HEAD)
	_head.rotation.x = 0.2
	var made := BowlingAssembly.new()
	made.ball(Vector3(0.052, 0.088, 0.054), Vector3.ZERO, "#1c1a1a r0.9")
	for i: int in 9:
		var x := (i - 4) * 0.0068
		var wide := sqrt(1.0 - pow(x / 0.034, 2.0))
		var rib: Array[Vector3] = []
		for k: int in 17:
			var angle := TAU * k / 16.0
			rib.append(Vector3(x, sin(angle) * 0.05 * lerpf(0.72, 1.0, wide), cos(angle) * 0.032 * wide))
		made.tube(rib, 0.0017, "chrome", 5)
	for y: float in [-0.004, 0.004]:
		var band: Array[Vector3] = []
		for k: int in 21:
			band.append(Vector3(cos(TAU * k / 20.0) * 0.0325, y, sin(TAU * k / 20.0) * 0.0325))
		made.tube(band, 0.0032, "chrome", 6)
	made.rounded(Vector3(0.026, 0.05, 0.03), 0.008, Vector3(0, -0.058, 0), "chrome")
	made.cylinder(0.012, 0.03, Vector3(0, -0.075, 0), "chrome")
	part(made.build(), Vector3.ZERO, _head)
