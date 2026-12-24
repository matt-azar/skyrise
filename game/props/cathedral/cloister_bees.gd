extends Prop
## Two straw hives. Bees must be told the news, so the player tells them what has been done on the
## verger's round. They pay in honey.

const WORDS := "res://data/cathedral/cloister.json"
const FLIERS := 9
const REPLIES: Array[String] = ["The hum drops half a tone. They are taking it in.", "A pause, and then the whole hive goes on together.", "One comes to the door, looks at you, and goes back to say so.", "They seem pleased. It is hard to tell with bees."]

var told: Array = []

var _news: Dictionary = {}
var _hum: AudioStreamPlayer3D
var _fliers: MultiMeshInstance3D
var _tell: Interactable
var _time := 0.0
var _near := false
var _busy := false


func _ready() -> void:
	remember()
	_news = Building.read_json(WORDS).news
	_hum = loop("loop_rome_brutus_bees", Vector3(0, 0.8, 0), -16.0, 5.5)
	_tell = handle("Tell the bees the news", Vector3(1.2, 0.46, 0.44), Vector3(0, 0.8, 0), _speak)
	var jar := BowlingAssembly.new()
	jar.lathe([Vector2(0, 0), Vector2(0.036, 0), Vector2(0.042, 0.02), Vector2(0.04, 0.07), Vector2(0.032, 0.082), Vector2(0, 0.082)], Vector3.ZERO, "#c07a18 r0.12")
	jar.lathe([Vector2(0.036, 0), Vector2(0.041, 0.002), Vector2(0.041, 0.018), Vector2(0, 0.022)], Vector3(0, 0.08, 0), "#d9cfb8 r0.9")
	part(jar.build(), Vector3(0.62, 0.55, 0.12))
	handle("Taste the honey", Vector3(0.14, 0.18, 0.16), Vector3(0.62, 0.62, 0.14), func(_player: Player) -> void:
		if told.is_empty():
			Captions.say(self, "It would be rude. You have not told them anything yet.")
			return
		sound("slurp", Vector3(0.6, 0.7, 0.2), -16.0, 1.2)
		Captions.say(self, ["Lavender, mostly, and something of candle.", "Thick and dark. The bees have been in the sacristy again."][told.size() % 2]))
	_fliers = MultiMeshInstance3D.new()
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	var dot := SphereMesh.new()
	dot.radius = 0.006
	dot.height = 0.009
	dot.radial_segments = 6
	dot.rings = 3
	dot.material = Blocks.material("#3a2812 r0.7")
	many.mesh = dot
	many.instance_count = FLIERS
	_fliers.multimesh = many
	_fliers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fliers.custom_aabb = AABB(Vector3(-1.2, 0.4, -0.4), Vector3(2.4, 1.2, 2.0))
	add_child(_fliers)
	_fliers.hide()


func _speak(_player: Player) -> void:
	if _busy:
		return
	var line := _next()
	if line.is_empty():
		Captions.say(self, "There is nothing new. You tell them that, and they take it well.")
		return
	_busy = true
	Captions.say(self, "You tell the bees, quietly: “%s”" % line, 3.6)
	var swell := create_tween()
	swell.tween_property(_hum, ^"pitch_scale", 0.88, 1.2)
	swell.parallel().tween_property(_hum, ^"volume_db", -5.0, 1.2)
	swell.tween_interval(1.6)
	swell.tween_property(_hum, ^"pitch_scale", 1.0, 1.5)
	swell.parallel().tween_property(_hum, ^"volume_db", -16.0, 1.5)
	await get_tree().create_timer(3.7, false).timeout
	Captions.say(self, REPLIES[(told.size() - 1) % REPLIES.size()])
	_busy = false


## The next thing they have not heard, which then counts as told.
func _next() -> String:
	var ready: Array = ["arrived"]
	var here := Cathedral.of(self)
	if here != null:
		ready.append_array(here.kept())
	for id: String in ready:
		if not told.has(id):
			told.append(id)
			return String(_news.get(id, "Something has been done, and done well."))
	return ""


func _process(delta: float) -> void:
	var near := CathedralCloister.near(self, 6.0)
	if near != _near:
		_near = near
		_fliers.visible = near
		if near:
			_hum.play()
		else:
			_hum.stop()
	if not near:
		return
	_time += delta
	for i: int in FLIERS:
		var home := Vector3(-0.34 if i % 2 else 0.32, 0.62, 0.24)
		var t := _time * (0.5 + 0.07 * i) + i * 2.1
		var out := 0.5 - 0.5 * cos(t)
		var at := home + Vector3(sin(t * 1.7 + i) * 0.5, 0.12 + 0.3 * sin(t * 1.3 + i * 0.7), 0.35 + 0.45 * absf(sin(t * 0.9))) * out
		at += Vector3(sin(_time * 21.0 + i), cos(_time * 17.0 + i * 2.0), 0) * 0.006
		_fliers.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))


func capture() -> Dictionary:
	return {"told": told}


func restore(state: Dictionary) -> void:
	told = (state.get("told", []) as Array).duplicate()
