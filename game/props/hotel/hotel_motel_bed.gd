class_name HotelMotelBed
extends Prop
## A bed that shakes for a quarter. The coin box is on the wall side table.

const SECONDS := 24.0

var left := 0.0

var _top: Node3D
var _hum: AudioStreamPlayer3D
var _lamp: MeshInstance3D
var _seat: Seat
var _lying: HotelOddLying


func _ready() -> void:
	_top = pivot(Vector3.ZERO)
	rounded(Vector3(1.4, 0.2, 1.98), 0.05, Vector3(0, 0.43, 0), "#efe6d2 r0.9", _top)
	rounded(Vector3(1.5, 0.3, 1.56), 0.045, Vector3(0, 0.42, 0.24), "hotel_odd_bedspread", _top)
	rounded(Vector3(1.47, 0.06, 0.24), 0.028, Vector3(0, 0.55, -0.5), "#f2ead8 r0.9", _top)
	for side: float in [-1.0, 1.0]:
		var pillow := part(Shapes.sphere(Vector3(0.64, 0.2, 0.44), Blocks.material("#f2ead8 r0.9"), 20), Vector3(side * 0.35, 0.6, -0.76), _top)
		pillow.rotation.x = -0.2
	_hum = loop("loop_hotel_odd_bed", Vector3(0, 0.3, 0), -7.0, 9.0)
	# The coin box, on a bracket by the pillow.
	var coins := pivot(Vector3(-0.86, 0.62, -0.62))
	coins.rotation.y = 0.5
	rounded(Vector3(0.12, 0.2, 0.1), 0.012, Vector3.ZERO, "chrome", coins)
	cylinder(0.014, 0.6, Vector3(0, -0.32, -0.02), "metal", coins)
	box(Vector3(0.1, 0.11, 0.004), Vector3(0, 0.03, 0.051), "#b8431c r0.5", coins)
	box(Vector3(0.03, 0.004, 0.004), Vector3(0, -0.055, 0.051), "#0a0a0a", coins)
	words("RELAX-O-BED", 0.0125, Vector3(0, 0.058, 0.054), Color(1.0, 0.93, 0.78), "sign", coins)
	words("25¢", 0.034, Vector3(0, 0.03, 0.054), Color(1.0, 0.8, 0.35), "sign", coins)
	words("Massage 25 cents", 0.0085, Vector3(0, -0.006, 0.054), Color(1.0, 0.93, 0.78), "sign", coins)
	_lamp = part(Shapes.sphere(Vector3.ONE * 0.014, Blocks.material("#ff9a30 g3"), 8), Vector3(0.036, -0.054, 0.05), coins)
	_lamp.hide()
	handle("Put in a quarter", Vector3(0.18, 0.3, 0.16), Vector3.ZERO, func(by: Player) -> void:
		if not Hands.has(self, "quarter"):
			Captions.say(self, "The coin box takes quarters.")
			return
		Hands.of(by).discard()
		sound("hotel_odd_coin", coins.position, -8.0)
		await get_tree().create_timer(0.8, false).timeout
		if is_inside_tree():
			shake(), coins)
	_seat = Seat.new()
	_seat.name = "Edge"
	_seat.position = Vector3(0.6, 0.58, 0.35)
	_seat.rotation.y = PI / 2.0
	_seat.size = Vector3(1.0, 0.95, 0.4)
	add_child(_seat)
	_lying = HotelOddLying.new()
	_lying.name = "Lying"
	_lying.prompt = "Lie down"
	_lying.hint = "Look around. Walk to get up."
	_lying.position = Vector3(-0.05, 0.62, 0.0)
	add_child(_lying)
	Blocks.add_shape(_lying, "Shape", Vector3(1.1, 0.2, 1.9), Vector3.ZERO)
	_lying.view = Marker3D.new()
	_lying.add_child(_lying.view)
	_lying.view.transform = Transform3D(Basis.looking_at(Vector3(0.12, -0.06, 1.0)), Vector3(-0.26, 0.36, -0.62))
	_lying.rest = _lying.view.basis
	set_process(false)


func shake() -> void:
	left = SECONDS
	_lamp.show()
	_hum.play()
	fact("motel_bed")
	set_process(true)


func _process(delta: float) -> void:
	left -= delta
	var time := Time.get_ticks_msec() / 1000.0
	var fade := smoothstep(0.0, 1.5, left)
	_top.position = Vector3(sin(time * 61.0) * 0.0022, absf(sin(time * 53.0)) * 0.004, sin(time * 47.0) * 0.0016) * fade
	_hum.pitch_scale = lerpf(0.55, 1.0, fade)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var on_it := player != null and (player.seat == _seat or player.station == _lying)
	if on_it:
		player.rumble = 0.006 * fade
		if player.station == _lying: # A station holds the camera, so shake what it follows.
			_lying.view.position.y = 0.36 + sin(time * 59.0) * 0.0028 * fade
	elif player != null and player.rumble > 0.0 and player.global_position.distance_to(global_position) < 12.0:
		player.rumble = 0.0
	if left <= 0.0:
		if on_it:
			player.rumble = 0.0
		_top.position = Vector3.ZERO
		_lamp.hide()
		_hum.stop()
		set_process(false)


func _exit_tree() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if left > 0.0 and player != null:
		player.rumble = 0.0
