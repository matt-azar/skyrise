extends Prop
## Headphones on a hook. While worn, whatever is playing off the air comes
## through clearly, to line up the next record. The cord only goes so far.

const CORD := 4.5
const LIFT_DB := 15.0

var worn := false

var _pair: Node3D
var _handle: Interactable
var _hush: AudioStreamPlayer
var _alone := 0.0
var _air: RadioAir


func _ready() -> void:
	_pair = pivot(Vector3.ZERO)
	var band: Array[Vector3] = []
	for i: int in 13:
		var turn := PI * i / 12.0
		band.append(Vector3(cos(turn) * 0.082, -0.075 + sin(turn) * 0.092, 0.05))
	tube(band, 0.0075, "#241d18 r0.6", _pair)
	for side: float in [-1.0, 1.0]:
		var cup := pivot(Vector3(side * 0.08, -0.1, 0.05), _pair)
		cup.rotation.z = PI / 2.0
		cylinder(0.037, 0.024, Vector3(0, -side * 0.008, 0), "#c9b48a r0.35 m0.5", cup)
		cylinder(0.035, 0.022, Vector3(0, side * 0.014, 0), "#17130f r0.9", cup)
	tube([Vector3(-0.09, -0.135, 0.05), Vector3(-0.1, -0.22, 0.05), Vector3(-0.05, -0.28, 0.04), Vector3(0.0, -0.22, 0.02), Vector3(0.01, -0.12, 0.0)], 0.0028, "#17130f r0.7", _pair)
	_handle = handle("Put on the headphones", Vector3(0.24, 0.28, 0.14), Vector3(0, -0.08, 0.05), func(_player: Player) -> void: wear(not worn))
	_hush = AudioStreamPlayer.new()
	Sounds.set_up()
	_hush.stream = Sounds.stream("loop_radio_cue")
	_hush.volume_db = -26.0
	add_child(_hush)
	set_process(false)
	FloorManager.when_complete(_connect)


func _connect() -> void:
	_air = RadioAir.on(self)


func wear(now: bool) -> void:
	worn = now
	_pair.visible = not worn
	_handle.prompt = "Hang up the headphones" if worn else "Put on the headphones"
	sound("radio_ctl_spring", Vector3.ZERO, -16.0, 1.6)
	_alone = 0.0
	set_process(worn)
	if not worn:
		_hush.stop()
		_level(false)


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null or player.global_position.distance_to(global_position) > CORD:
		wear(false)
		Captions.say(self, "The cord runs out before you do. You hang them up.")
		return
	var cued := _level(true)
	if cued == _hush.playing:
		if cued:
			_hush.stop()
		else:
			_hush.play()
	if not cued:
		_alone += delta
		if _alone > 7.0 and _alone - delta <= 7.0:
			Captions.say(self, "Nothing cued. Just a room, with someone in it.")


## Brings up the channels that are not on the air. Returns whether any plays.
func _level(up: bool) -> bool:
	var cued := false
	for channel: int in RadioAir.Channel.size():
		var bus := AudioServer.get_bus_index(RadioAir.bus_of(channel))
		if bus < 0:
			continue
		var closed := up and _air != null and not _air.is_open(channel)
		AudioServer.set_bus_volume_db(bus, LIFT_DB if closed else 0.0)
		cued = cued or (closed and _air.is_busy(channel))
	return cued


func _exit_tree() -> void:
	_level(false)
