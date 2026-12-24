extends Prop
## The rail around the Well, and what hangs on it. Nobody can fall in. Things
## can, and they come back.

const SURFACE := -0.35
const RETURN_SECONDS := 45.0
const REEL := Vector3(-1.95, 1.12, 2.84)
const HOOK := Vector3(1.42, 0.66, 2.93)
const SOUNDINGS: Array[String] = [
	"Forty-three meters. No bottom.",
	"Forty-four meters. No bottom.",
	"Sixty-one meters. No bottom.",
	"The line has stopped. Something is holding it.",
	"It has let go. Forty-three meters.",
	"Forty-three meters. The weight came back polished.",
]

var soundings := 0
var ring_home := true

var _reel: Node3D
var _line: MeshInstance3D
var _weight: MeshInstance3D
var _busy := false
var _ring: MeshInstance3D
var _ring_handle: Interactable
var _look_again := 0.0
var _sunk: Dictionary[Node, float] = {}


func _ready() -> void:
	remember()
	_reel = pivot(REEL)
	var drum := WellKit.new()
	var across := Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0.07, 0, 0))
	drum.lathe([Vector2(0, 0), Vector2(0.11, 0), Vector2(0.11, 0.012), Vector2(0.06, 0.02), Vector2(0.06, 0.12), Vector2(0.11, 0.128), Vector2(0.11, 0.14), Vector2(0, 0.14)] as Array[Vector2], across, WellKit.BRASS, 1.0, 28)
	for i: int in 7:
		drum.lathe([Vector2(0.058, 0.02 + i * 0.0145), Vector2(0.078, 0.027 + i * 0.0145), Vector2(0.058, 0.035 + i * 0.0145)] as Array[Vector2], across, Color("#a89a78"), 0.0, 18)
	drum.rod(Vector3(0.07, 0, 0), Vector3(0.12, 0, 0), 0.012, WellKit.IRON, 0.5)
	drum.box(Vector3(0.012, 0.13, 0.022), Vector3(0.12, 0.05, 0), WellKit.BRASS, 1.0)
	drum.rod(Vector3(0.12, 0.1, 0), Vector3(0.19, 0.1, 0), 0.014, Color("#4a2b18"))
	part(drum.mesh(WellBell._paint()), Vector3.ZERO, _reel)
	_line = cylinder(0.003, 1.0, Vector3.ZERO, "#b8aa86 r0.9")
	_weight = lathe([Vector2(0, 0), Vector2(0.03, 0.01), Vector2(0.036, 0.1), Vector2(0.02, 0.17), Vector2(0, 0.18)], Vector3.ZERO, "#3a3d3f r0.4 m0.8")
	_pay_out(0.35)
	handle("Take a sounding", Vector3(0.42, 0.4, 0.36), REEL + Vector3(0, 0.02, 0.12), _on_sounded)
	var sign_words := WellKit.new()
	var face := Transform3D(Basis.IDENTITY, Vector3(0, 0.695, 2.885))
	sign_words.words("DO NOT LEAN", 0.062, face, WellKit.PAINT)
	sign_words.words("It leans back.", 0.036, face.translated_local(Vector3(0, -0.085, 0)), WellKit.BRASS, "serif")
	part(sign_words.mesh(WellBell._paint()), Vector3.ZERO)
	_ring = _make_ring(self)
	_ring.transform = _on_hook()
	_ring_handle = handle("Take the life ring", Vector3(0.74, 0.74, 0.16), HOOK + Vector3(0, 0, 0.06), _on_ring)
	handle("Throw in a sardine", Vector3(0.36, 0.4, 0.36), Vector3(2.3, 0.22, 3.3), _on_fed)
	handle("Listen at the drain", Vector3(0.7, 0.1, 0.24), Vector3(-0.95, 0.05, 3.32), _on_listened)


func _on_hook() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, PI / 2.0), HOOK + Vector3(0, 0, 0.05))


static func _make_ring(parent: Node3D) -> MeshInstance3D:
	var kit := WellKit.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.2
	torus.outer_radius = 0.35
	torus.rings = 32
	torus.ring_segments = 10
	kit.add(torus, Transform3D.IDENTITY, Color("#e4dfce"))
	for i: int in 4:
		var angle := PI / 4.0 + i * PI / 2.0
		var place := Transform3D(Basis(Vector3.UP, angle), Vector3(sin(angle), 0, cos(angle)) * 0.275)
		var band: Array[Vector2] = [Vector2(0.077, -0.045), Vector2(0.081, -0.04), Vector2(0.081, 0.04), Vector2(0.077, 0.045)]
		kit.lathe(band, place * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO), Color("#a8321f"), 0.0, 14)
	var rope: Array[Vector3] = []
	for i: int in 49:
		var angle := TAU * i / 48.0
		rope.append(Vector3(sin(angle), 0, cos(angle)) * (0.362 + 0.03 * absf(sin(angle * 2.0 + PI / 2.0))))
	kit.tube(rope, 0.008, Color("#c8b98e"), 0.0, 6)
	var node := MeshInstance3D.new()
	var letters := "FATHOM"
	for i: int in letters.length():
		var angle := (i - (letters.length() - 1) / 2.0) * 0.2
		kit.words(letters[i], 0.062, Transform3D(Basis(Vector3.UP, -angle) * Basis(Vector3.RIGHT, -PI / 2.0), Vector3(sin(angle) * 0.275, 0.0765, -cos(angle) * 0.275)), Color("#12222c"), "sign")
	node.mesh = kit.mesh(WellBell._paint())
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
	return node


func capture() -> Variant:
	return {"soundings": soundings}


func restore(state: Variant) -> void:
	soundings = int((state as Dictionary).get("soundings", 0))


# --- Things to do ---

## Lowers the weight on its line, and reads what the line says.
func _on_sounded(_player: Player) -> void:
	if _busy:
		return
	_busy = true
	var held := soundings == 3
	var speaker := loop("loop_aquarium_well_winch", REEL, -14.0)
	speaker.pitch_scale = 1.6
	speaker.play()
	var tween := create_tween()
	tween.tween_method(_pay_out, 0.35, 7.0, 4.6).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(_reel, "rotation:x", -34.0, 4.6).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_callback(func() -> void:
		_splash(Vector2(REEL.x, REEL.z - 0.35), 0.4)).set_delay(1.3)
	tween.tween_callback(func() -> void:
		speaker.stop()
		Captions.say(self, SOUNDINGS[mini(soundings, SOUNDINGS.size() - 1)], 3.4)
		soundings += 1
		fact("well_sounding"))
	if held:
		# The line draws tight, and gives a little.
		for i: int in 3:
			tween.tween_property(_reel, "rotation:x", -34.6, 0.25).set_delay(0.5)
			tween.tween_property(_reel, "rotation:x", -34.0, 0.4)
	else:
		tween.tween_interval(1.8)
	tween.tween_callback(speaker.play)
	tween.tween_method(_pay_out, 7.0, 0.35, 3.8).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(_reel, "rotation:x", 0.0, 3.8).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void:
		speaker.queue_free()
		_busy = false)


func _pay_out(length: float) -> void:
	var top := REEL + Vector3(0, 0.0, -0.33)
	_line.position = top + Vector3.DOWN * length / 2.0
	_line.scale.y = length
	_weight.position = top + Vector3.DOWN * (length + 0.17)
	_weight.visible = _weight.position.y > SURFACE - 0.6


func _on_ring(player: Player) -> void:
	if ring_home:
		var held := Held.new(&"life_ring", "Life ring", Vector3(0.7, 0.16, 0.7))
		var mesh := _make_ring(held)
		mesh.position.y = 0.08
		held.pose = Transform3D(Basis(Vector3.RIGHT, 1.1) * Basis(Vector3.BACK, 0.2), Vector3(0.42, -0.5, -0.85))
		held.verb = "Throw"
		held.on_use = _throw
		held.mass = 2.0
		Hands.of(player).take(held)
		_hang(false)
	elif Hands.has(self, "life_ring"):
		Hands.of(player).discard()
		_hang(true)
		sound("click", HOOK, -6.0, 0.6)


func _hang(home: bool) -> void:
	ring_home = home
	_ring.visible = home
	_ring_handle.prompt = "Take the life ring" if home else "Hang up the life ring"


func _throw(player: Player) -> void:
	var dropped := Hands.of(player).put_down()
	if dropped != null:
		dropped.linear_velocity = -player.camera.global_basis.z * 4.0 + Vector3.UP * 1.6


func _on_fed(_player: Player) -> void:
	var fish := part(_sardine(), Vector3(2.3, 0.5, 3.2))
	var landing := Vector3(randf_range(0.6, 1.8), SURFACE, randf_range(0.6, 1.6))
	var from := fish.position
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		fish.position = from.lerp(landing, t) + Vector3.UP * sin(t * PI) * 1.05
		fish.rotation = Vector3(t * 5.0, 0.6, t * 2.0), 0.0, 1.0, 0.75)
	tween.tween_callback(func() -> void:
		fish.queue_free()
		_splash(Vector2(landing.x, landing.z), 1.0)
		var shaft := WellShaft.of(self)
		if shaft != null and shaft.tank != null:
			shaft.tank.feed(&"sardines", shaft.tank.to_local(to_global(landing + Vector3.DOWN * 0.2))))


static func _sardine() -> ArrayMesh:
	var kit := WellKit.new()
	kit.add(Shapes.sphere(Vector3(0.028, 0.042, 0.17), null, 12), Transform3D.IDENTITY, Color("#8fa4ac"), 0.9)
	kit.add(Shapes.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.045, 0.034), Vector2(0.034, 0), Vector2(0.045, -0.034)]), 0.004, null), Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(0, 0, 0.075)), Color("#5d6f78"), 0.6)
	return kit.mesh(WellBell._paint())


func _on_listened(_player: Player) -> void:
	sound("aquarium_well_song", Vector3(-0.95, -1.0, 3.3), 3.0, 1.35)
	fact("well_drain")


# --- What falls in ---

func _process(delta: float) -> void:
	_look_again -= delta
	if _look_again > 0.0:
		return
	var waited := 0.15 - _look_again
	_look_again = 0.15
	for body: Node in _sunk.keys():
		if not is_instance_valid(body):
			_sunk.erase(body)
			continue
		_sunk[body] -= waited
		if _sunk[body] <= 0.0:
			_sunk.erase(body)
			_give_back(body as Hands.Dropped)
	var floors := FloorManager.containing(self)
	if floors == null or floors.floor_root == null:
		return
	for body: Node in floors.floor_root.get_children():
		if body is Hands.Dropped and not _sunk.has(body):
			var at := to_local((body as Hands.Dropped).global_position)
			if absf(at.x) < WellShaft.HALF.x and absf(at.z) < WellShaft.HALF.y and at.y < SURFACE + 0.05 and at.y > -3.8:
				_swallow(body as Hands.Dropped, at)


func _swallow(body: Hands.Dropped, at: Vector3) -> void:
	_splash(Vector2(at.x, at.z), 1.0)
	body.linear_velocity *= 0.15
	body.linear_damp = 7.0
	body.gravity_scale = 0.5
	var shaft := WellShaft.of(self)
	if shaft != null and shaft.tank != null:
		for food: String in shaft.tank.facts.food:
			if String(body.item.id).contains(food):
				shaft.tank.feed(StringName(food), shaft.tank.to_local(body.global_position))
				body.queue_free()
				return
	_sunk[body] = RETURN_SECONDS


## It is back beside the rail, and wet.
func _give_back(body: Hands.Dropped) -> void:
	if String(body.item.id) == "life_ring":
		body.queue_free()
		_hang(true)
	else:
		body.linear_velocity = Vector3.ZERO
		body.angular_velocity = Vector3.ZERO
		body.linear_damp = 0.4
		body.gravity_scale = 1.0
		body.global_position = to_global(Vector3(randf_range(0.85, 1.7), 0.1, 3.45))
	sound("aquarium_well_drip", Vector3(1.4, 0.2, 3.2), -4.0)


func _splash(at: Vector2, strength: float) -> void:
	sound("aquarium_well_splash", Vector3(at.x, SURFACE, at.y), -10.0 + 6.0 * strength, 1.6 - 0.4 * strength)
	var shaft := WellShaft.of(self)
	if shaft != null and shaft.tank != null:
		shaft.ripple(at, strength)
