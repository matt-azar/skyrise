extends Prop
## The bronze clock in the middle of the hall. It stopped on October 29, 1929, at
## twenty-nine past ten. Wound, it goes, and it is right.

var running := false

var _hands: Array[Array] = []
var _tick: AudioStreamPlayer3D
var _handle: Interactable


func _ready() -> void:
	remember()
	for i: int in 4:
		var face := pivot(Vector3(0, 2.42, 0))
		face.rotation.y = i * PI / 2.0
		var plate := cylinder(0.17, 0.02, Vector3(0, 0, 0.2), "#efe4c4 r0.4 g0.5", face)
		plate.rotation.x = PI / 2.0
		for hour: int in 12:
			var way := Vector3(sin(TAU * hour / 12.0), cos(TAU * hour / 12.0), 0)
			var mark := box(Vector3(0.008, 0.03, 0.002), way * 0.14 + Vector3(0, 0, 0.212), "#1c1a18 r0.6", face)
			mark.rotation.z = -TAU * hour / 12.0
		BarMesh.merge(face)
		var short := pivot(Vector3(0, 0, 0.215), face)
		box(Vector3(0.012, 0.09, 0.002), Vector3(0, 0.035, 0), "#1c1a18 r0.4", short)
		var long := pivot(Vector3(0, 0, 0.218), face)
		box(Vector3(0.008, 0.13, 0.002), Vector3(0, 0.055, 0), "#1c1a18 r0.4", long)
		_hands.append([short, long])
	_tick = loop("loop_hotel_clocks", Vector3(0, 2.4, 0), -12.0, 12.0)
	_handle = handle("Wind the clock", Vector3(0.5, 0.5, 0.5), Vector3(0, 1.75, 0), func(_player: Player) -> void:
		running = not running
		sound("penthouse_clock_wind" if running else "vault_tick", Vector3(0, 2.2, 0), -6.0)
		Captions.say(self, "It goes. It was only waiting to be asked." if running else "It goes straight back to twenty-nine past ten.")
		_show())
	_show()


func capture() -> Variant:
	return running


func restore(state: Variant) -> void:
	running = bool(state)
	_show()


func _process(_delta: float) -> void:
	if running and Engine.get_process_frames() % 30 == 0:
		_show()


func _show() -> void:
	var minutes := 10 * 60 + 29
	if running:
		var now := Time.get_time_dict_from_system()
		minutes = int(now.hour) * 60 + int(now.minute)
	for pair: Array in _hands:
		(pair[0] as Node3D).rotation.z = -TAU * minutes / 720.0
		(pair[1] as Node3D).rotation.z = -TAU * minutes / 60.0
	_handle.prompt = "Stop the clock" if running else "Wind the clock"
	if running and not _tick.playing:
		_tick.play()
	elif not running:
		_tick.stop()
