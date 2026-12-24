extends Prop
## A wishing funnel. A cent let go at the rim circles down for a long time.

const RIM := 0.44
const THROAT := 0.028
const TOP := 1.02
const DEEP := 0.62
const SECONDS := 13.0

var given := 0

var _coin: MeshInstance3D
var _time := -1.0
var _angle := 0.0
var _roll: AudioStreamPlayer3D
var _count: Label3D
var _handle: Interactable


func _ready() -> void:
	remember()
	var bowl: Array[Vector2] = []
	for i: int in 25: # Up the outside, then down the inside.
		var radius := lerpf(THROAT, RIM + 0.03, i / 24.0)
		bowl.append(Vector2(radius + 0.012, _height(radius) - 0.014))
	bowl.append(Vector2(RIM + 0.05, _height(RIM + 0.03) + 0.012))
	for i: int in 25:
		var radius := lerpf(RIM + 0.03, THROAT, i / 24.0)
		bowl.append(Vector2(radius, _height(radius)))
	lathe(bowl, Vector3.ZERO, "#c9a45c r0.22 m0.75")
	_coin = cylinder(0.012, 0.0024, Vector3.ZERO, MuseumCoin.COPPER)
	_coin.hide()
	_roll = loop("loop_museum_coin_roll", Vector3(0, TOP - 0.1, 0), -10.0, 12.0)
	_count = words("", 0.05, Vector3(0, 0.485, 0.262), Color("e6dcc0"), "typed")
	_handle = handle("", Vector3(1.0, 0.25, 1.0), Vector3(0, TOP - 0.02, 0), _drop)
	set_process(false)
	_show()


func capture() -> Variant:
	return given


func restore(state: Variant) -> void:
	given = int(state)
	_show()


func is_rolling() -> bool:
	return _time >= 0.0


func _show() -> void:
	_count.text = "%06d" % (41873 + given)
	_handle.prompt = "Let go of a coin"


func _drop(player: Player) -> void:
	if not Hands.has(self, "museum_coin"):
		Captions.say(self, "The dish beside it has coins." if not is_rolling() else "The last coin is still rolling.")
		return
	if is_rolling():
		return
	Hands.of(player).discard()
	var from := to_local(player.global_position)
	_angle = atan2(from.x, from.z)
	_time = 0.0
	_coin.show()
	_roll.play()
	fact("museum/funnel")
	set_process(true)


func _process(delta: float) -> void:
	_time += delta
	var part_done := clampf(_time / SECONDS, 0.0, 1.0)
	var radius := lerpf(RIM, THROAT * 0.4, pow(part_done, 1.25))
	# As on a real one, it circles faster the tighter it gets.
	var spin := 2.6 * pow(RIM / maxf(radius, 0.03), 0.85)
	_angle += spin * delta
	_coin.position = Vector3(sin(_angle) * radius, _height(radius) + 0.012, cos(_angle) * radius)
	var lean := lerpf(0.35, 1.15, part_done)
	_coin.basis = Basis(Vector3.UP, _angle) * Basis(Vector3.BACK, PI / 2.0 - lean) * Basis(Vector3.UP, _angle * 6.0)
	_roll.pitch_scale = clampf(0.55 + spin * 0.055, 0.5, 2.4)
	if part_done < 1.0:
		return
	_time = -1.0
	_coin.hide()
	_roll.stop()
	sound("museum_coin_drop", Vector3(0, 0.4, 0), -6.0)
	given += 1
	_show()
	set_process(false)


static func _height(radius: float) -> float:
	return TOP - DEEP * pow(maxf(0.0, 1.0 - (radius - THROAT) / (RIM + 0.03 - THROAT)), 2.6)
