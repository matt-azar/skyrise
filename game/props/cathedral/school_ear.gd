class_name CathedralSchoolEar
extends Prop
## One of two bronze shells in the wall of the north passage, 25 m apart. The curved vault carries
## sound from one to the other: the transept's clock to the west one, the wind at the west end to
## the east one. A tap, and the player's own steps, come back a moment later.

const PAIR := &"cathedral_school_ears"
const LISTENS := 8.0 ## Seconds
const NEAR := 3.0
const THERE_AND_BACK := 0.15 ## Seconds for sound to go 50 m
const MOUTH := Vector3(0, 1.5, 0.2)
const LOUD := -8.0
const SILENT := -50.0

@export var east := false

## What was heard last from the other end.
var heard := ""

var _far: AudioStreamPlayer3D
var _fade: Tween
var _organ_at := -INF


func _ready() -> void:
	add_to_group(PAIR)
	var hush := loop("loop_cathedral_school_hush", Vector3(0, 1.5, 0.05), -18.0, 4.0)
	hush.autoplay = true
	hush.play()
	_far = loop("loop_cathedral_nave_wind" if east else "loop_cathedral_transept_tick", MOUTH, SILENT, 5.0)
	handle("Tap the shell", Vector3(0.44, 0.5, 0.1), Vector3(0, 1.62, 0.05), func(_player: Player) -> void: tap())
	handle("Listen", Vector3(0.6, 0.62, 0.08), Vector3(0, 1.05, 0.04), func(_player: Player) -> void: listen())
	FloorManager.when_complete(_start)


func _start() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null:
		player.stepped.connect(_on_stepped.bind(player))
	var here := Cathedral.of(self)
	if here != null:
		here.news.connect(_on_news)


func other() -> CathedralSchoolEar:
	for ear: Node in get_tree().get_nodes_in_group(PAIR):
		if ear != self:
			return ear as CathedralSchoolEar
	return null


func tap() -> void:
	sound("cathedral_school_tin", MOUTH, -8.0, 0.8)
	_return("cathedral_school_tin", -18.0, 0.78)


func listen() -> void:
	var organ := _now() - _organ_at < 4.0
	heard = "the organ" if organ else "the wind at the west end" if east else "the clock in the transept"
	Captions.say(self, "You can hear %s." % heard, 4.0)
	if _fade != null:
		_fade.kill()
	if not _far.playing:
		_far.volume_db = SILENT
		_far.play()
	_fade = create_tween()
	_fade.tween_property(_far, "volume_db", LOUD, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_fade.tween_interval(LISTENS)
	_fade.tween_property(_far, "volume_db", SILENT, 1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_fade.tween_callback(_far.stop)


func _return(noise: String, volume: float, pitch: float) -> void:
	await get_tree().create_timer(THERE_AND_BACK, false).timeout
	if is_inside_tree():
		sound(noise, MOUTH, volume, pitch)


func _on_stepped(_speed: float, player: Player) -> void:
	if player.global_position.distance_to(to_global(Vector3(0, 0, 0.6))) < NEAR:
		_return("step_hard_%d" % randi_range(0, 7), -20.0, 0.92)


func _on_news(what: StringName, about: Dictionary) -> void:
	if what == &"organ_note" and bool(about.get("down", false)):
		_organ_at = _now()


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
