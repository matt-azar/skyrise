extends Prop
## Figures of the games' characters on a stepped stand. Each does its one trick.

const SPOTS: Array[Vector3] = [Vector3(-0.38, 1.03, -0.06), Vector3(0, 1.03, -0.06), Vector3(0.38, 1.03, -0.06),
		Vector3(-0.38, 0.93, 0.1), Vector3(0, 0.93, 0.1), Vector3(0.38, 0.93, 0.1)]
const ORDER: Array[String] = ["moth", "shade", "keeper", "cat", "lamp", "robot"]
const SAYS: Dictionary[String, String] = {
	"moth": "It turns toward the nearest light.", "shade": "It is a little nearer the edge than it was.",
	"keeper": "\"Home, home, home,\" says a very small speaker.", "cat": "Something inside it purrs.",
	"lamp": "The last one lit.", "robot": "Three steps out, three steps back. The key turns by itself.",
}

var _figures: Dictionary[String, Node3D] = {}
var _lamp: OmniLight3D
var _busy: Dictionary[String, Tween] = {}


func _ready() -> void:
	var stands := ModelKit.new()
	for i: int in ORDER.size():
		var id := ORDER[i]
		stands.rod(0.075, 0.014, SPOTS[i] + Vector3(0, 0.007, 0), "#15131c", Vector3.ZERO, ModelKit.Look.GLOSS, 0.07, 28)
		stands.ring(0.073, 0.0022, SPOTS[i] + Vector3(0, 0.004, 0), "#c9a45a", Vector3.ZERO, ModelKit.Look.METAL)
		var figure := pivot(SPOTS[i] + Vector3(0, 0.014, 0))
		var kit := ModelKit.new()
		Characters.build(kit, id)
		kit.finish(figure, 16.0)
		_figures[id] = figure
		handle("Touch %s" % Characters.title(id).replace("The ", "the "), Vector3(0.17, 0.22, 0.13), SPOTS[i] + Vector3(0, 0.12, 0), _touch.bind(id))
		await FloorManager.breathe(self)
	_skyline(stands)
	stands.finish(self)
	_lamp = lamp(SPOTS[4] + Vector3(0, 0.17, 0.09), Color("ffc866"), 0.25, 1.0)
	lamp(Vector3(0, 1.5, 0.5), Color("e8d6ff"), 0.8, 1.6)


func touch(id: String) -> void:
	_touch(null, id)


func _touch(_player: Player, id: String) -> void:
	if _busy.has(id) and _busy[id].is_running():
		return
	Captions.say(self, SAYS[id])
	var figure := _figures[id]
	var rest := SPOTS[ORDER.find(id)] + Vector3(0, 0.014, 0)
	var tween := create_tween()
	_busy[id] = tween
	match id:
		"moth":
			sound("museum_wings", rest, -8.0)
			tween.tween_property(figure, "rotation:y", figure.rotation.y + (0.9 if figure.rotation.y < 0.5 else -0.9), 0.8).set_trans(Tween.TRANS_SINE)
			for i: int in 4:
				tween.parallel().tween_property(figure, "position:y", rest.y + 0.012, 0.09).set_delay(i * 0.2)
				tween.parallel().tween_property(figure, "position:y", rest.y, 0.09).set_delay(i * 0.2 + 0.1)
		"shade": # It only moves when nobody is looking straight at it, so it is quick.
			sound("museum_cloth", rest, -8.0, 0.7)
			tween.tween_property(figure, "position:z", minf(figure.position.z + 0.005, rest.z + 0.02), 0.05)
		"keeper":
			sound("page", rest, -14.0, 1.6)
			for i: int in 3:
				tween.tween_property(figure, "rotation:z", 0.1, 0.16)
				tween.tween_property(figure, "rotation:z", -0.1, 0.16)
			tween.tween_property(figure, "rotation:z", 0.0, 0.1)
		"cat":
			sound("greenhouse_purr", rest, -6.0)
			for i: int in 6:
				tween.tween_property(figure, "scale", Vector3(1.03, 0.98, 1.03), 0.16)
				tween.tween_property(figure, "scale", Vector3.ONE, 0.16)
		"lamp":
			sound("switch", rest, -10.0, 1.3)
			tween.tween_property(_lamp, "light_energy", 1.6, 0.1)
			tween.tween_interval(1.5)
			tween.tween_property(_lamp, "light_energy", 0.25, 1.2)
		"robot":
			for i: int in 6:
				var out := 0.012 * (i + 1 if i < 3 else 5 - i)
				tween.tween_callback(sound.bind("museum_tick", rest, -4.0, 0.8))
				tween.tween_property(figure, "rotation:z", 0.09 if i % 2 == 0 else -0.09, 0.12)
				tween.parallel().tween_property(figure, "position:z", rest.z + out, 0.2)
			tween.tween_property(figure, "rotation:z", 0.0, 0.1)


## Rooftops cut from card behind them, some windows lit.
func _skyline(kit: ModelKit) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 21
	for layer: int in 2:
		var x := -0.575
		while x < 0.53:
			var wide := minf(random.randf_range(0.07, 0.13), 0.575 - x)
			var tall := random.randf_range(0.14, 0.3) + (0.12 if layer == 0 else 0.0)
			var z := -0.155 + layer * 0.012
			kit.box(Vector3(wide, tall, 0.006), Vector3(x + wide / 2.0, 1.03 + tall / 2.0, z), "#1d2350" if layer == 0 else "#11142e")
			for i: int in 5:
				if random.randf() < 0.6:
					kit.box(Vector3(0.008, 0.012, 0.001), Vector3(x + random.randf_range(0.012, wide - 0.012), 1.03 + random.randf_range(0.06, tall - 0.012), z + 0.0036),
							"#e0a04a" if layer == 0 else "#ffc866", 0.0, Vector3.ZERO, ModelKit.Look.GLOW)
			x += wide
