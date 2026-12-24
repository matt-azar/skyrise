extends Prop
## Five clock radios that all say 12:00. Setting them works, for a while.

var _words: Label3D
var _set_for := 0.0
var _next := 0.0
var _lit := true


func _ready() -> void:
	_words = words("", 0.052, Vector3(0, 0.065, 0.0815), Color(1.8, 0.35, 0.25), "terminal")
	handle("Set the clocks", Vector3(1.3, 0.16, 0.2), Vector3(0, 0.08, 0), func(_player: Player) -> void:
		_set_for = 12.0
		_lit = true
		sound("mall_beep", Vector3(0, 0.1, 0.1), -8.0, 0.9)
		_show())
	_show()


func _process(delta: float) -> void:
	_next -= delta
	if _next > 0.0:
		return
	_next = 0.6
	_set_for = maxf(_set_for - 0.6, 0.0)
	_lit = _set_for > 0.0 or not _lit
	_show()


func _show() -> void:
	var now := Time.get_datetime_dict_from_system()
	var text := "%2d:%02d" % [(int(now.hour) + 11) % 12 + 1, now.minute] if _set_for > 0.0 else "12:00"
	_words.text = "      ".join([text, text, text, text, text]) if _lit else ""
