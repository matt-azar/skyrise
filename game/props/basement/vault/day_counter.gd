extends Prop
## Days since the shelter's door was shut on October 27, 1962. It has not stopped,
## and nobody winds it.

const SHUT := {"year": 1962, "month": 10, "day": 27}

var _digits: Array[Label3D] = []
var _second: Node3D
var _tick: AudioStreamPlayer3D


static func days() -> int:
	var now := Time.get_date_dict_from_system()
	return floori((Time.get_unix_time_from_datetime_dict({"year": now.year, "month": now.month, "day": now.day, "hour": 0, "minute": 0, "second": 0})
			- Time.get_unix_time_from_datetime_dict({"year": SHUT.year, "month": SHUT.month, "day": SHUT.day, "hour": 0, "minute": 0, "second": 0})) / 86400.0)


func _ready() -> void:
	rounded(Vector3(1.0, 0.5, 0.1), 0.02, Vector3(0, 0, 0.05), "#6d7a6c r0.45 m0.2")
	box(Vector3(0.9, 0.08, 0.004), Vector3(0, 0.17, 0.101), "#e2b834 r0.6")
	for i: int in 5:
		rounded(Vector3(0.13, 0.2, 0.03), 0.01, Vector3(-0.3 + i * 0.15, -0.03, 0.095), "#16181a r0.35")
		box(Vector3(0.13, 0.003, 0.002), Vector3(-0.3 + i * 0.15, -0.03, 0.1125), "#000000 r1")
	BarMesh.merge(self)
	words("DAYS WITH THE DOOR SHUT", 0.058, Vector3(0, 0.17, 0.105), Color("1c1e1e"), "sign")
	for i: int in 5:
		_digits.append(words("0", 0.17, Vector3(-0.3 + i * 0.15, -0.03, 0.1115), Color("f0ead2"), "sign"))
	_second = pivot(Vector3(0.44, -0.19, 0.105))
	box(Vector3(0.004, 0.03, 0.002), Vector3(0, 0.012, 0), "#c23a2c r0.4", _second)
	_tick = loop("loop_hotel_tick", Vector3(0, 0, 0.1), -18.0, 6.0)
	FloorManager.when_complete(_tick.play)
	handle("Set it back to zero", Vector3(1.0, 0.5, 0.12), Vector3(0, 0, 0.06), func(_player: Player) -> void:
		for label: Label3D in _digits:
			label.text = "0"
		sound("vault_flap", Vector3.ZERO, -8.0)
		await get_tree().create_timer(2.2, false).timeout
		sound("vault_flap", Vector3.ZERO, -4.0, 0.9)
		_show()
		Captions.say(self, "It goes back to %d. It would know." % days()))
	_show()


func _process(_delta: float) -> void:
	_second.rotation.z = -TAU * (int(Time.get_ticks_msec() / 1000.0) % 60) / 60.0


func _show() -> void:
	var text := "%05d" % days()
	for i: int in 5:
		_digits[i].text = text[i]
