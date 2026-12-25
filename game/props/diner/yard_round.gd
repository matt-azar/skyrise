class_name DinerYardRound
extends Prop
## A merry-go-round. Push it by a bar, or ride and kick at the ground.

const WIDE := 1.0
const FASTEST := 4.6 # Radians a second.

var turning := 0.0
var seat: PierSeat

var _deck: Node3D
var _hum: AudioStreamPlayer3D


func _ready() -> void:
	process_priority = -2
	_deck = pivot(Vector3(0, 0.24, 0))
	var made := BowlingAssembly.new()
	var colors: Array[String] = [DinerYard.TURQUOISE, DinerYard.CREAM, DinerYard.CHERRY, DinerYard.CREAM, DinerYard.BUTTER, DinerYard.CREAM]
	for i: int in 6:
		var wedge := PackedVector2Array([Vector2.ZERO])
		for step: int in 7:
			wedge.append(Vector2.from_angle(TAU * (i + step / 6.0) / 6.0) * WIDE)
		made.prism(wedge, 0.03, Vector3.ZERO, colors[i], Vector3(-90, 0, 0))
		var out := Vector2.from_angle(TAU * i / 6.0)
		# A bent bar from the rim to the post in the middle, bare where it is held.
		var bar: Array[Vector3] = [Vector3(out.x * 0.93, 0.01, -out.y * 0.93), Vector3(out.x * 0.93, 0.56, -out.y * 0.93), Vector3(out.x * 0.86, 0.68, -out.y * 0.86), Vector3(out.x * 0.74, 0.74, -out.y * 0.74), Vector3(out.x * 0.06, 0.76, -out.y * 0.06)]
		made.tube(bar, 0.017, DinerYard.STEEL, 8)
		var worn := Vector2.from_angle(TAU * (i + 0.5) / 6.0) * 0.72
		made.cylinder(0.16, 0.002, Vector3(worn.x, 0.0155, -worn.y), "#8b8a80 r0.6 m0.3", Vector3.ZERO, 16)
	made.lathe([Vector2(WIDE, -0.05), Vector2(WIDE + 0.018, -0.03), Vector2(WIDE + 0.018, 0.005), Vector2(WIDE, 0.018), Vector2(WIDE - 0.02, 0.018)], Vector3.ZERO, DinerYard.STEEL, Vector3.ZERO, 48)
	made.lathe([Vector2(0.075, 0), Vector2(0.07, 0.74), Vector2(0.055, 0.8), Vector2(0, 0.82)], Vector3.ZERO, DinerYard.CHERRY, Vector3.ZERO, 20)
	part(made.build(), Vector3.ZERO, _deck)
	var mount := pivot(Vector3(0, 0, 0.62), _deck) # Facing the post, with their back to the world.
	seat = PierSeat.add(self, "Ride the merry-go-round", "[Space]  Kick      [Esc]  Get off", Vector3(1.9, 0.64, 1.9), Vector3(0, 0.72, 0), mount, Vector3(0, 0.72, 0.05))
	seat.began.connect(func() -> void:
		if turning < 0.6:
			push(0.5))
	seat.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and not event.is_echo():
			push(0.55))
	var shove := handle("Push the merry-go-round", Vector3(2.1, 0.32, 2.1), Vector3(0, 0.2, 0), func(_by: Player) -> void: push(1.0))
	shove.name = "Push"
	_hum = loop("loop_diner_yard_round", Vector3(0, 0.2, 0), -14.0, 14.0)
	set_process(false)
	Blocks.light_from_probes(self)


func push(by: float) -> void:
	turning = minf(turning + by, FASTEST)
	if not _hum.playing:
		_hum.play(randf() * 6.0)
	set_process(true)


func _process(delta: float) -> void:
	_deck.rotation.y += turning * delta
	turning *= exp(-(0.055 if seat.in_use() else 0.11) * delta)
	turning = maxf(turning - 0.03 * delta, 0.0)
	_hum.pitch_scale = 0.5 + turning * 0.28
	_hum.volume_db = -28.0 + 14.0 * minf(turning / 2.0, 1.0)
	if turning <= 0.0:
		_hum.stop()
		set_process(false)
