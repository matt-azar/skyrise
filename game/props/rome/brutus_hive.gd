extends Prop
## A straw hive on its bench. The bees are in for the night.

const HEARD: Array[String] = ["They hum in their sleep.", "One of them turned over.", "Forty thousand, and every one content with a single ruler.", "They hum in their sleep."]

var _hum: AudioStreamPlayer3D
var _listened := 0
var _near := false


func _ready() -> void:
	_hum = loop("loop_rome_brutus_bees", Vector3(0, 0.8, 0), -17.0, 5.0)
	handle("Put an ear to the hive", Vector3(0.5, 0.48, 0.48), Vector3(0, 0.82, 0), func(_player: Player) -> void:
		Captions.say(self, HEARD[_listened % HEARD.size()], 3.0)
		_listened += 1
		var swell := create_tween()
		swell.tween_property(_hum, ^"volume_db", -5.0, 0.8)
		swell.tween_interval(2.5)
		swell.tween_property(_hum, ^"volume_db", -17.0, 1.2))
	handle("Take some honeycomb", Vector3(0.24, 0.16, 0.24), Vector3(0.5, 0.62, 0.02), _honey)
	for i: int in 3:
		rounded(Vector3(0.05, 0.02, 0.035), 0.004, Vector3(0.48 + 0.035 * (i % 2), 0.6 + 0.017 * i, 0.03 * (i - 1)), "#c98a25 r0.3").rotation.y = i * 0.9


func _honey(player: Player) -> void:
	var comb := Held.new(&"honeycomb", "Honeycomb", Vector3(0.06, 0.03, 0.05))
	comb.verb = "Eat"
	comb.pose.origin = Vector3(0.16, -0.17, -0.4)
	var body := MeshInstance3D.new()
	body.mesh = Blocks.rounded_mesh(Vector3(0.055, 0.022, 0.04), 0.004, "#d2962c r0.25")
	body.position.y = 0.011
	comb.add_child(body)
	comb.on_use = func(eater: Player) -> void:
		Sounds.play(eater, "slurp", Vector3(0, 1.5, -0.2), -14.0, 1.2)
		Captions.say(eater, "“Honey-heavy” is the word for it.", 3.0)
		Hands.of(eater).discard()
	Hands.of(player).take(comb)


func _process(_delta: float) -> void:
	var near := RomeBrutusModels.player_near(self, 5.0)
	if near != _near:
		_near = near
		if near:
			_hum.play()
		else:
			_hum.stop()
