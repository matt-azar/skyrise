extends Prop
## Paper fans for the congregation. Fanning yourself makes the candles dip.

var _shown: Array[Node3D] = []


func _ready() -> void:
	for i: int in 6:
		var fan := HauntedPaperFan.build()
		add_child(fan)
		fan.position = Vector3(-0.11 + i * 0.045, 0.79, 0)
		fan.rotation = Vector3(0, PI / 2.0, randf_range(-0.08, 0.08))
		_shown.append(fan)
	handle("Take a fan", Vector3(0.34, 0.42, 0.26), Vector3(0, 0.95, 0), _take)


func _take(by: Player) -> void:
	if Hands.has(self, "paper_fan"):
		Hands.of(by).discard()
		_shown[0].visible = true
		return
	_shown[0].visible = false
	var held := Held.new(&"paper_fan", "Paper fan", Vector3(0.22, 0.3, 0.03))
	var fan := HauntedPaperFan.build()
	held.add_child(fan)
	held.verb = "Fan yourself"
	held.pose = Transform3D(Basis.from_euler(Vector3(-0.2, 0.35, -0.15)), Vector3(0.24, -0.36, -0.55))
	held.on_use = func(player: Player) -> void:
		var tween := held.create_tween()
		for turn: int in 4:
			tween.tween_property(fan, ^"rotation:y", 0.7 if turn % 2 == 0 else -0.5, 0.17).set_trans(Tween.TRANS_SINE)
		tween.tween_property(fan, ^"rotation:y", 0.0, 0.2)
		Sounds.play(held, "curtain", Vector3.ZERO, -22.0, 1.7)
		var house := HauntedHouse.of(held)
		if house != null:
			house.gutter(player.camera.to_global(Vector3(0, 0, -1.2)), 2.2)
	Hands.of(by).take(held)
