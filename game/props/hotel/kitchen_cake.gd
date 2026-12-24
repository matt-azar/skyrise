extends Prop
## A chocolate cake on a stand, under glass. Slices come off with a plate in
## hand. When it is gone and nobody is looking, there is a whole one again.

const SLICES := 8

var left := SLICES

var _pieces: Array[Node3D] = []
var _dome: Node3D
var _tween: Tween


func _ready() -> void:
	remember()
	HotelFood.turned(self, [0.0, 0.0, 0.075, 0.0, 0.07, 0.01, 0.018, 0.02, 0.015, 0.09, 0.03, 0.105, 0.165, 0.112, 0.168, 0.122, 0.0, 0.122], Vector3.ZERO, "hotel_china", 36)
	HotelFood.turned(self, [0.164, 0.115, 0.17, 0.115, 0.17, 0.121, 0.164, 0.121], Vector3.ZERO, "hotel_gold", 36)
	for i: int in SLICES:
		var piece := HotelFood.cake_slice(self)
		piece.position = Vector3(0, 0.123, 0)
		piece.rotation.y = TAU * i / SLICES + PI / 8.0
		_pieces.append(piece)
	_dome = pivot(Vector3(0, 0.124, 0))
	HotelFood.turned(_dome, [0.15, 0.0, 0.153, 0.0, 0.153, 0.09, 0.13, 0.125, 0.0, 0.14], Vector3.ZERO, "#dcecec r0.03 a0.07", 36)
	HotelFood.ball(_dome, Vector3(0.03, 0.03, 0.03), Vector3(0, 0.153, 0), "hotel_gold")
	handle("Cut a slice of cake", Vector3(0.33, 0.32, 0.33), Vector3(0, 0.16, 0), _cut)
	var timer := Timer.new()
	timer.wait_time = 5.0
	timer.autostart = true
	timer.timeout.connect(func() -> void:
		var hotel := Hotel.of(self)
		if left <= 0 and hotel != null and not hotel.is_watched(global_position + Vector3.UP * 0.2):
			restore(SLICES))
	add_child(timer)
	Blocks.light_from_probes(self)


func capture() -> Variant:
	return left


func restore(state: Variant) -> void:
	left = int(state)
	for i: int in SLICES:
		_pieces[i].visible = i < left


func _cut(player: Player) -> void:
	if left <= 0:
		Captions.say(self, "There are only crumbs left.")
		return
	_lift()
	if not Hands.has(self, "plate"):
		Captions.say(self, "Chocolate cake. You need a plate.")
		return
	restore(left - 1)
	HotelFood.swap(player, HotelFood.held_dish({"id": "cake", "done": 1.0}))
	sound("splat", Vector3.UP * 0.15, -20.0, 1.4)
	if left == 0:
		Captions.say(self, "That was the last slice.")


func _lift() -> void:
	sound("hotel_china", Vector3.UP * 0.2, -14.0, 1.3)
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_dome, "position", Vector3(0.05, 0.34, -0.1), 0.3).set_trans(Tween.TRANS_SINE)
	_tween.tween_interval(1.3)
	_tween.tween_property(_dome, "position", Vector3(0, 0.124, 0), 0.35).set_trans(Tween.TRANS_SINE)
