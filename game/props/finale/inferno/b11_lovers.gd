class_name B11Lovers
extends Prop
## The two who go together. They pass the ledge again and again, more slowly than the rest, and
## each time a light falls on them. Whoever calls to them while they are near is answered, and
## the wind is silent until they have spoken.

const OUT := 12.7 # Meters from the middle of the shaft, where they pass.
const FAR_OUT := 8.6
const SIZE := 1.3
const STAYS := 13.0 ## Seconds they stay when they are called.
const SAID: Array[int] = [100, 103, 106] # The first line of each of the three things they say.

var is_near := false
var called := 0 ## How many times they have been called.

var _off := 80.0 # Degrees ahead of the player.
var _height := 0.0
var _caught := 0.0
var _stays := 0.0
var _pair: Node3D
var _light: OmniLight3D
var _call: Interactable
var _marble: Array[ShaderMaterial] = []
var _time := 0.0


func _ready() -> void:
	_pair = pivot(Vector3.ZERO)
	_pair.scale = Vector3.ONE * SIZE
	for each: Array in [["b11_lover", Vector3(0.1, -0.9, 0), "#d9cdbf"], ["b11_beloved", Vector3(-0.42, -1.05, 0.12), "#e6dccf"]]:
		var marble := FinaleFigures.stone(Color(String(each[2])), 0.6, 0.0, 0.12)
		marble.set_shader_parameter(&"seen", Vector2(0.4, 0.42))
		var figure := FinaleFigures.one(each[0], marble)
		figure.position = each[1]
		_pair.add_child(figure)
		_marble.append(marble)
	_light = OmniLight3D.new()
	_light.light_color = Color("#ffe9cf")
	_light.omni_range = 6.5
	_light.light_energy = 0.0
	add_child(_light)
	_call = handle("Call to them", Vector3(3.0, 2.6, 3.4), Vector3.ZERO, func(_who: Player) -> void: call_to_them())
	_call.enabled = false
	_call.collision_layer = 0


## They come to the ledge and speak. The words are Francesca's.
func call_to_them() -> void:
	if _stays > 0.0:
		return
	called += 1
	_stays = STAYS
	(FinaleAct.here(self) as B11Wind).hush(STAYS)
	sound("moby_masthead_wings", _pair.position, -10.0)
	var words := FinalePoem.lines("inferno", 5)
	for first: int in SAID:
		await get_tree().create_timer(0.8).timeout
		if not is_inside_tree():
			return
		var said: Array[String] = []
		for line: int in range(first - 1, first + 2):
			said.append(String(words[line]).trim_suffix("”"))
		Captions.say(self, "\\n".join(said), 3.2)
		await get_tree().create_timer(3.2).timeout
		if not is_inside_tree():
			return


func _process(delta: float) -> void:
	var wind := FinaleAct.here(self) as B11Wind
	if wind == null or wind.player() == null:
		return
	_time += delta
	_stays = maxf(_stays - delta, 0.0)
	var here := wind.along()
	if _stays > 0.0:
		_off = lerpf(_off, 9.0, 1.0 - exp(-1.6 * delta))
	else:
		# Quick on the far side, and slow as they pass.
		_off = wrapf(_off - lerpf(8.0, 30.0, smoothstep(15.0, 80.0, absf(_off))) * delta, -180.0, 180.0)
	var away := (1.0 - cos(deg_to_rad(_off))) / 2.0
	var eye := B11Wind.on_ledge(here).y + 1.5
	_height = lerpf(_height, eye, 1.0 - exp(-1.2 * delta))
	var a := B11Wind.START + deg_to_rad(here + _off)
	var out_ := lerpf(OUT, FAR_OUT, smoothstep(0.0, 0.3, away))
	_pair.position = Vector3(cos(a) * out_, _height + 0.1 + away * 5.5 + 0.18 * sin(_time * 0.9), sin(a) * out_)
	# Head first the way the wind goes, which is toward the start of the ledge.
	_pair.rotation = Vector3(-0.1 + 0.06 * sin(_time * 0.8), PI - a, 0.16 + 0.08 * sin(_time * 0.6))
	_caught = lerpf(_caught, 1.0 if _stays > 0.0 else smoothstep(42.0, 14.0, absf(_off)), 1.0 - exp(-2.5 * delta))
	_light.position = _pair.position + Vector3(cos(a) * 1.6, 2.2, sin(a) * 1.6)
	_light.light_energy = 1.4 * _caught
	_light.visible = _caught > 0.02
	for marble: ShaderMaterial in _marble:
		marble.set_shader_parameter(&"rim", 0.12 + 0.3 * _caught)
	_call.position = _pair.position
	is_near = absf(_off) < 32.0
	var can := is_near and _stays <= 0.0
	if can != _call.enabled:
		_call.enabled = can
		_call.collision_layer = Interactable.LAYER if can else 0

