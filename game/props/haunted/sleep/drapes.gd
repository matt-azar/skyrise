class_name HauntedSleepDrapes
extends HauntedSleep
## Curtains on a window. The origin is on the floor at the wall, below the
## middle of the window, facing the room. One pair breathes, asleep, until
## somebody comes near.

const TOP := 2.46
const DROP := 2.4
const GATHERED := 0.3

@export var width := 1.7
@export var material := "haunted_velvet_plum"
@export var drawn_shut := false
@export var breathes := false
## Handprints on the glass, for the spirit lantern.
@export var prints := false

var shut := false

var _halves: Array[Node3D] = []
var _uses: Array[Interactable] = []
var _breath: AudioStreamPlayer3D
var _depth := 0.0


func _ready() -> void:
	remember()
	var rod := pivot(Vector3.ZERO)
	tube([Vector3(-width / 2.0 - 0.1, TOP + 0.02, 0.1), Vector3(width / 2.0 + 0.1, TOP + 0.02, 0.1)] as Array[Vector3], 0.014, "haunted_brass", rod)
	for side: float in [-1.0, 1.0]:
		ball(0.028, Vector3(side * (width / 2.0 + 0.11), TOP + 0.02, 0.1), "haunted_brass", rod)
		tube([Vector3(side * (width / 2.0 - 0.02), TOP + 0.02, 0), Vector3(side * (width / 2.0 - 0.02), TOP + 0.02, 0.1)] as Array[Vector3], 0.008, "haunted_brass", rod)
	# A valance in three swags.
	for i: int in 3:
		var swag := part(folded([Vector2(0.05, 0), Vector2(0.17, 0.05), Vector2(0.2, 0.14), Vector2(0.17, 0.24)] as Array[Vector2], Vector2(width / 1.05, 0.36), 9, 0.05, cloth(material)), Vector3((i - 1) * width / 3.0, TOP - 0.2, 0.12), rod)
		swag.scale = Vector3(0.33 / 0.4 * 1.15, 1, 1)
	fuse(rod)
	for side: float in [-1.0, 1.0]:
		var half := pivot(Vector3(side * width / 2.0, TOP, 0.1))
		part(pleated(1.0, DROP, 7, 0.03, cloth(material)), Vector3.ZERO, half)
		half.rotation.y = 0.0 if side < 0.0 else PI
		_halves.append(half)
		_uses.append(handle("", Vector3(0.3, DROP, 0.14), Vector3.ZERO, func(_player: Player) -> void: draw_to(not shut)))
	if prints:
		HauntedVeil.over(drawn(DRAWN + "handprints.png", Vector2(0.75, 0.75), Vector3(0.05, 1.25, 0.0), self, true))
	if breathes:
		_breath = loop("loop_haunted_sleep_breath", Vector3(0, 1.4, 0.15), -7.0, 6.0)
		FloorManager.when_complete(_breath.play)
		tend(9.0)
	else:
		set_process(false)
	draw_to(drawn_shut, true)


func capture() -> Variant:
	return shut


func restore(state: Variant) -> void:
	draw_to(bool(state), true)


func draw_to(now: bool, instant := false) -> void:
	shut = now
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		var goal := width * (0.51 if now else 0.5 * GATHERED)
		_uses[i].prompt = "Open the curtains" if now else "Draw the curtains"
		_uses[i].position = Vector3(side * (0.2 if now else width / 2.0 - 0.12), TOP - DROP / 2.0, 0.12)
		if instant:
			_halves[i].scale.x = goal
		else:
			create_tween().tween_property(_halves[i], "scale:x", goal, 0.9).set_trans(Tween.TRANS_SINE)
	if not instant:
		sound("hotel_curtain", Vector3(0, TOP, 0.1), -10.0, 0.9)
		if breathes and not now:
			Captions.say(self, "Nobody is behind them. The window is shut, and always was.")


func _process(delta: float) -> void:
	var is_asleep := shut and not is_close(1.5)
	_depth = move_toward(_depth, 1.0 if is_asleep else 0.0, delta * (0.4 if is_asleep else 2.5))
	_breath.volume_db = -60.0 if _depth < 0.02 else linear_to_db(_depth) - 7.0
	# In step with the sound, which is a breath every five seconds.
	var t := _breath.get_playback_position() / 5.0
	var chest := pow(maxf(sin(PI * clampf(t * 5.0 / 1.9, 0.0, 1.0)), 0.0), 1.0) if t < 0.19 else 1.0 - smoothstep(0.42, 0.88, t)
	for half: Node3D in _halves:
		half.rotation.x = (-1.0 if half.rotation.y == 0.0 else 1.0) * 0.085 * chest * _depth
