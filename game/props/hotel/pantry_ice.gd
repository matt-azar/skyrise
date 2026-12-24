extends Prop
## An ice maker with a flap. Scoop some into a bucket, or a glass.

var _flap: Node3D
var _hum: AudioStreamPlayer3D


func _ready() -> void:
	_flap = pivot(Vector3(0, 0.98, 0.1))
	rounded(Vector3(0.6, 0.03, 0.36), 0.01, Vector3(0, 0, 0.17), "chrome", _flap)
	rounded(Vector3(0.2, 0.02, 0.03), 0.008, Vector3(0, 0.018, 0.33), "hotel_brass", _flap)
	for i: int in 34:
		var cube := rounded(Vector3.ONE * 0.034, 0.006, Vector3(0.24 * sin(i * 2.4) * sqrt(i / 34.0), 0.86 + 0.012 * (i % 4), 0.26 + 0.12 * cos(i * 2.4) * sqrt(i / 34.0)), "#dceef4 r0.05 a0.55")
		cube.rotation = Vector3(i, i * 1.7, i * 0.6)
	_hum = loop("loop_freezer", Vector3(0, 0.4, 0), -24.0, 6.0)
	_hum.autoplay = true
	handle("Take some ice", Vector3(0.62, 0.22, 0.4), Vector3(0, 0.98, 0.26), _take)
	Blocks.light_from_probes(self)


func _enter_tree() -> void:
	if _hum != null:
		_hum.play()


func _take(player: Player) -> void:
	var lift := create_tween()
	lift.tween_property(_flap, "rotation:x", -1.25, 0.3).set_trans(Tween.TRANS_SINE)
	lift.tween_interval(1.0)
	lift.tween_property(_flap, "rotation:x", 0.0, 0.3).set_trans(Tween.TRANS_SINE)
	sound("ice_drop", Vector3(0, 0.95, 0.3), -8.0)
	var hands := Hands.of(player)
	if hands.item != null:
		Captions.say(self, "A full bin, every time.")
		return
	var bucket := HotelFood.held("ice", "Ice bucket", Vector3(0.18, 0.19, 0.18), Vector3(0.12, -0.32, -0.48))
	HotelFood.turned(bucket, [0.0, 0.0, 0.065, 0.0, 0.085, 0.16, 0.09, 0.164, 0.084, 0.166, 0.078, 0.158, 0.06, 0.01, 0.0, 0.01], Vector3.ZERO, "#d8d4c8 r0.18 m0.65")
	HotelFood.turned(bucket, [0.0845, 0.14, 0.088, 0.145, 0.0845, 0.15], Vector3.ZERO, "hotel_gold")
	for i: int in 12:
		HotelFood.soft(bucket, Vector3.ONE * 0.032, 0.006, Vector3(0.05 * sin(i * 2.4), 0.14 + 0.01 * (i % 3), 0.05 * cos(i * 2.4)), "#dceef4 r0.05 a0.55").rotation = Vector3(i, i * 1.7, 0)
	bucket.verb = "Rattle it"
	bucket.on_use = func(by: Player) -> void: Sounds.play(by.camera, "ice_drop", Vector3(0, -0.2, -0.4), -10.0)
	hands.take(bucket)
