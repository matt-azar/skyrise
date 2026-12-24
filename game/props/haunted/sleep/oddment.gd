class_name HauntedSleepOddment
extends HauntedSleep
## Something small to touch. It gives a little and says one of its lines. The
## look is data: boxes or a model.

@export var prompt := "Look"
@export var lines: PackedStringArray = []
@export var noise := ""
@export var noise_db := -10.0
@export var pitch := 1.0
## The space to point at, standing on the origin.
@export var size := Vector3(0.2, 0.2, 0.2)
## How far it hops, in meters.
@export var hop := 0.02
## A page in data/documents/haunted_sleep.json to hold up instead of a line.
@export var page := ""
## The page once a spirit is at rest, as "page spirit".
@export var page_after := ""

var _times := 0
var _tween: Tween


func _ready() -> void:
	handle(prompt, size, Vector3(0, size.y / 2.0, 0), _touch)


func _touch(player: Player) -> void:
	if not noise.is_empty():
		sound(noise, Vector3(0, size.y / 2.0, 0), noise_db, pitch * randf_range(0.96, 1.04))
	if hop > 0.0 and (_tween == null or not _tween.is_running()):
		_tween = create_tween().set_trans(Tween.TRANS_SINE)
		_tween.tween_property(self, "position:y", position.y + hop, 0.09)
		_tween.tween_property(self, "position:y", position.y, 0.13)
	if not page.is_empty():
		var after := page_after.split(" ")
		var home := house()
		read(player, after[0] if after.size() == 2 and home != null and home.is_rested(after[1]) else page, Vector3(0, size.y + 0.01, 0))
	elif not lines.is_empty():
		say_next(Array(Array(lines), TYPE_STRING, "", null), _times)
	_times += 1
