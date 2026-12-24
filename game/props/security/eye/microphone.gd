extends Prop
## The announcer's microphone. A chime goes round the tiers, somebody reads a
## notice, and the tiers answer a moment later than they should.

const LINES: Array[String] = ["notice_1", "notice_2", "notice_3", "notice_4", "notice_5"]

var _next := 0
var _busy := false


func _ready() -> void:
	remember()
	handle("Make an announcement", Vector3(0.16, 0.4, 0.16), Vector3(0, 0.2, 0), _speak)


func _speak(_player: Player) -> void:
	if _busy:
		return
	_busy = true
	fact("security_announcement")
	sound("security_intake_chime", Vector3(0, 3.0, 0), 4.0)
	await get_tree().create_timer(1.6, false).timeout
	Voice.add_to(self).speak("security_eye/" + LINES[_next])
	_next = (_next + 1) % LINES.size()
	await get_tree().create_timer(6.0, false).timeout
	_busy = false


func capture() -> Dictionary:
	return {"next": _next}


func restore(state: Dictionary) -> void:
	_next = int(state.get("next", 0)) % LINES.size()
