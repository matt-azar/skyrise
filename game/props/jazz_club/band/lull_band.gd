class_name LullBand
extends Node3D
## The band at the Lull. See "Sharing" in docs/jazz_club.md. This is only its outline so far.

signal started(tune: String)
signal ended(tune: String)
signal beat(number: int)
signal chorus(number: int)
## A note that the player played.
signal struck(part: StringName, note: int, force: float)

const GROUP := &"jazz_club_band"
const PARTS: Array[StringName] = [&"piano", &"bass", &"drums", &"guitar", &"trumpet", &"tenor", &"clarinet", &"trombone"]

var tune := ""
var playing := false
var clock := 0.0


## The band on the floor a node is part of, or null, such as in a test of one prop.
static func of(node: Node) -> LullBand:
	return node.get_tree().get_first_node_in_group(GROUP) as LullBand if node.is_inside_tree() else null


func _enter_tree() -> void:
	add_to_group(GROUP)


func play(tune_id: String) -> void:
	tune = tune_id
	playing = true
	started.emit(tune)


func stop() -> void:
	playing = false
	ended.emit(tune)


func tunes() -> Array[String]:
	return ["st_louis_blues", "after_youve_gone", "royal_garden_blues", "saints", "the_lull", "nobody_blues"]


func about(_tune_id: String) -> Dictionary:
	return {}


func beat_now() -> float:
	return 0.0


func chord_now() -> Dictionary:
	return {"name": "C7", "root": 0, "tones": [0, 4, 7, 10], "scale": [0, 2, 4, 5, 7, 9, 10]}


func next_solo(_part: StringName) -> float:
	return -1.0


func scale_note(_part: StringName, step: int) -> int:
	return 60 + step


func sit_in(_part: StringName) -> void:
	pass


func get_up() -> void:
	pass


func sound_note(part: StringName, note: int, force: float) -> void:
	struck.emit(part, note, force)


func let_go(_part: StringName, _note: int) -> void:
	pass


func takes(_tune_id: String) -> Dictionary:
	return {}


func set_level(_part: StringName, _volume_db: float) -> void:
	pass


func duck(_by_db: float) -> void:
	pass
