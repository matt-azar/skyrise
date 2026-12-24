class_name PierRollingPennies
extends PierRollingGame
## Copper Tide, a penny pusher. A paper cup of old pennies stands on the ledge and
## is never empty for long. A shelf goes in and out, and what falls off the front
## of the bed is won. The coins stay where they were left.

const CUP := 20 # Pennies in a cup.
const BED := 0.955 # Height of the bed.
const TOP := 1.4 # Where the slot is.
const MOST := 330
const HINT := "[Mouse]  Move the slot     [Click] or [Space]  Drop a penny"
const LAYOUT := "res://data/pier_rolling_pennies.json"

class Flying:
	var coin: PierRollingPennySim.Coin
	var at := Vector3.ZERO
	var speed := Vector3.ZERO
	var spin := 0.0
	var is_won := false
	var wait := 0.0

static var _coin_mesh: ArrayMesh

var sim := PierRollingPennySim.new()
var left := CUP
var won := 0
var slot := 0.0

var _heap: MultiMeshInstance3D
var _shelf: Node3D
var _chute: Node3D
var _cup_coins: MeshInstance3D
var _reels: PierRollingReels
var _motor: AudioStreamPlayer3D
var _flying: Array[Flying] = []
var _tray: Array[Transform3D] = []
var _since := 9.0
var _is_over := false


func _ready() -> void:
	remember()
	sim.restore(Building.read_json(LAYOUT).coins)
	_heap = PierRollingMold.crowd(_make_coin(), MOST, true)
	_heap.custom_aabb = AABB(Vector3(-0.5, 0.6, -0.4), Vector3(1, 0.9, 0.9))
	add_child(_heap)
	_shelf = pivot(Vector3(0, BED, 0))
	part(PierRollingMold.new().box(Vector3(0.8, 0.028, 0.32), Vector3(0, 0.0145, -0.16), "#a9a294 r0.35 m0.8")
			.box(Vector3(0.8, 0.02, 0.003), Vector3(0, 0.014, 0.001), "#8f3d31 r0.6", Vector3.ZERO, 0.001).mesh(), Vector3.ZERO, _shelf)
	_chute = pivot(Vector3(0, TOP, -0.225))
	part(PierRollingMold.new().box(Vector3(0.052, 0.09, 0.02), Vector3(0, 0.03, 0.012), "#a8874a r0.4 m0.7").box(Vector3(0.012, 0.06, 0.024), Vector3(0, 0.04, 0.014), "#1a1715")
			.box(Vector3(0.05, 0.012, 0.05), Vector3(0, 0.08, 0.0), "#a8874a r0.4 m0.7").mesh(), Vector3.ZERO, _chute)
	var heap := PierRollingMold.new()
	for i: int in 9:
		heap.rod(0.0165, 0.003, Vector3(0.013 * sin(i * 2.4), 0.004 * i, 0.013 * cos(i * 2.4)), "#a5673a r0.45 m0.6", Vector3(14 * sin(i * 1.7), 0, 14 * cos(i * 2.9)), 12)
	_cup_coins = part(heap.mesh(), Vector3(0.47, 0.915, 0.42))
	picture("tide", Vector2(0.98, 0.265), Vector3(0, 1.79, 0.352))
	picture("moonlight", Vector2(0.81, 0.425), Vector3(0, 1.2, -0.262))
	_reels = PierRollingReels.add(self, 2, Vector3(-0.3, 1.35, -0.247), 0.05)
	_motor = loop("loop_pier_rolling_shelf", Vector3(0, 0.9, -0.2), -15.0, 8.0)
	open_desk("Play the penny pusher", Vector3(1.05, 0.9, 0.7), Vector3(0, 1.2, 0.12))
	desk.hint = HINT
	desk.began.connect(_begin)
	desk.finished.connect(_stop)
	desk.pressed.connect(_on_pressed)
	_draw_coins()
	set_process(false)


func capture() -> Dictionary:
	return {"best": best, "coins": sim.capture()}


func restore(state: Dictionary) -> void:
	super(state)
	if state.has("coins"):
		sim.restore(state.coins)
		_draw_coins()


func _begin() -> void:
	look_from(Vector3(0, 1.5, 0.66), Vector3(0, 1.15, 0.0), 3.0, true)
	desk.field_of_view = 56.0
	_new_cup()
	_motor.play()
	set_process(true)


## Whatever was won so far is paid. The coins stay as they lie.
func _stop() -> void:
	if won > 0 and not _is_over:
		_pay()
	_is_over = true
	_motor.stop()


func _new_cup() -> void:
	left = CUP
	won = 0
	_is_over = false
	_tray.clear()
	_reels.turn_to(0)
	_cup_coins.show()
	_cup_coins.position.y = 0.915
	sound("pier_rolling_cup", _cup_coins.position, -9.0)


func _on_pressed(event: InputEvent) -> void:
	_slide_to(slot + dots(event).x * 0.0011)
	if not is_press(event):
		return
	if _is_over:
		_new_cup()
		desk.say_hint(HINT)
	elif left > 0 and _since > 0.16:
		drop()


func _slide_to(x: float) -> void:
	slot = clampf(x, -0.36, 0.36)


func drop() -> void:
	left -= 1
	_since = 0.0
	_cup_coins.position.y = 0.915 - 0.035 * (1.0 - float(left) / CUP)
	_cup_coins.visible = left > 0
	var flying := Flying.new()
	flying.coin = PierRollingPennySim.Coin.new()
	flying.at = Vector3(slot + randf_range(-0.004, 0.004), TOP, PierRollingPennySim.SLOT)
	flying.speed = Vector3(randf_range(-0.12, 0.12), -0.3, 0)
	_flying.append(flying)
	sound("pier_rolling_coin_in", _chute.position, -10.0, randf_range(0.95, 1.08))


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_since += delta
	if desk.in_use():
		_slide_to(slot + desk.stick().x * 0.5 * delta)
	_chute.position.x = lerpf(_chute.position.x, slot, 1.0 - exp(-18.0 * delta))
	sim.advance(delta)
	_shelf.position.z = PierRollingPennySim.FACE + sin((sim.time + (sim.between() - 1.0) * PierRollingPennySim.STEP) * TAU * PierRollingPennySim.BEAT) * PierRollingPennySim.TRAVEL
	if sim.landed > 0:
		sound("pier_rolling_coin_%d" % randi_range(0, 2), Vector3(0, BED, sim.face()), -13.0, randf_range(0.92, 1.1))
		sim.landed = 0
	for coin: PierRollingPennySim.Coin in sim.won:
		var over := Flying.new()
		over.coin = coin
		over.at = Vector3(coin.x, BED + coin.y, coin.z)
		over.speed = Vector3(0, 0, 0.12)
		over.is_won = true
		_flying.append(over)
	sim.won.clear()
	_fly(delta)
	_draw_coins()
	move_camera(delta)
	if left == 0 and not _is_over and _flying.is_empty() and _since > 5.0:
		_pay()
		_is_over = true
	if not desk.in_use() and _flying.is_empty() and sim.is_quiet():
		set_process(false)


func _pay() -> void:
	var tickets := 1
	for step: Vector2i in [Vector2i(10, 2), Vector2i(18, 3), Vector2i(27, 5), Vector2i(35, 7), Vector2i(45, 10), Vector2i(60, 12)]:
		if won >= step.x:
			tickets = step.y
	var words := pay_out("pennies", won, tickets)
	desk.say_hint("Pennies won: %s.     [Click]  Another cup     [Esc]  Leave" % words)


func _fly(delta: float) -> void:
	for i: int in range(_flying.size() - 1, -1, -1):
		var coin := _flying[i]
		coin.speed.y -= 9.8 * delta * (0.55 if not coin.is_won else 1.0) # The pins slow a coin down.
		coin.at += coin.speed * delta
		coin.spin += delta * 13.0
		if not coin.is_won:
			# Rattles down between the pins.
			var row := floori((coin.at.y - coin.speed.y * delta - 1.06) / 0.075)
			if coin.at.y > 1.06 and floori((coin.at.y - 1.06) / 0.075) != row:
				coin.speed.x = randf_range(-0.42, 0.42)
				coin.speed.y *= 0.45
				sound("pier_rolling_pin", coin.at, -20.0, randf_range(0.9, 1.2))
			coin.at.x = clampf(coin.at.x, -0.38, 0.38)
			if coin.at.y <= BED + 0.03:
				var laid := sim.add(coin.at.x, PierRollingPennySim.SLOT, PierRollingPennySim.SHELF)
				laid.y = 0.045
				sound("pier_rolling_coin_%d" % randi_range(0, 2), coin.at, -9.0, randf_range(0.95, 1.12))
				_flying.remove_at(i)
		elif coin.at.y < 0.7:
			var worth := 5 if coin.coin.silver else 1
			if desk.in_use():
				won += worth
				_reels.turn_to(mini(won, 99))
			sound("pier_rolling_tray", coin.at, -6.0, randf_range(0.9, 1.12))
			if worth > 1:
				sound("pier_rolling_chime", coin.at, -8.0)
			if _tray.size() < 40:
				_tray.append(Transform3D(Basis.from_euler(Vector3(randf_range(-0.25, 0.25), randf() * TAU, randf_range(-0.25, 0.25))),
						Vector3(clampf(coin.at.x * 0.7, -0.26, 0.26), 0.632 + 0.0016 * _tray.size(), 0.36 + randf_range(-0.03, 0.05))))
			if coin.coin.silver: # Another goes in at the back for the next player.
				sim.add(randf_range(-0.3, 0.3), PierRollingPennySim.SLOT, PierRollingPennySim.SHELF, true)
			_flying.remove_at(i)


func _draw_coins() -> void:
	var heap := _heap.multimesh
	var count := 0
	var share := sim.between()
	for coin: PierRollingPennySim.Coin in sim.coins:
		if count == MOST:
			break
		var tip := Vector3(coin.tip_x if coin.layer > 0 else 0.0, coin.turn, coin.tip_z if coin.layer > 0 else 0.0)
		_put(count, coin, Transform3D(Basis.from_euler(tip), Vector3(lerpf(coin.old_x, coin.x, share), BED + coin.y + 0.002, lerpf(coin.old_z, coin.z, share))))
		count += 1
	for flying: Flying in _flying:
		if count < MOST:
			var turned := Basis(Vector3.RIGHT, PI / 2.0) * Basis(Vector3.UP, flying.spin) if not flying.is_won else Basis(Vector3.RIGHT, flying.spin)
			_put(count, flying.coin, Transform3D(turned, flying.at))
			count += 1
	for lying: Transform3D in _tray:
		if count < MOST:
			heap.set_instance_transform(count, lying)
			heap.set_instance_color(count, Color(0.62, 0.36, 0.2))
			count += 1
	heap.visible_instance_count = count


func _put(i: int, coin: PierRollingPennySim.Coin, at: Transform3D) -> void:
	if coin.silver:
		at.basis = at.basis.scaled_local(Vector3(PierRollingPennySim.SILVER / PierRollingPennySim.RADIUS, 1, PierRollingPennySim.SILVER / PierRollingPennySim.RADIUS))
	_heap.multimesh.set_instance_transform(i, at)
	# Every coin has its own brown, and a few have gone green.
	var luck := fposmod(coin.turn * 7.13, 1.0)
	var copper := Color(0.74, 0.42, 0.22).lerp(Color(0.3, 0.17, 0.1), luck)
	if luck > 0.97:
		copper = Color(0.28, 0.42, 0.34)
	_heap.multimesh.set_instance_color(i, Color(0.86, 0.85, 0.8) if coin.silver else copper)


## A coin with its picture on both sides. Its color comes with each copy.
static func _make_coin() -> ArrayMesh:
	if _coin_mesh != null:
		return _coin_mesh
	const SIDES := 16
	var r := PierRollingPennySim.RADIUS * 0.985
	var half := PierRollingPennySim.THICK / 2.0 * 0.92
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load("res://art/textures/pier_rolling/penny.png")
	paint.vertex_color_use_as_albedo = true
	paint.metallic = 0.55
	paint.roughness = 0.42
	tool.set_material(paint)
	for face: int in 2:
		var up := 1.0 - 2.0 * face
		for i: int in SIDES:
			for step: int in [-1, i, i + 1] if face == 1 else [-1, i + 1, i]:
				var way := Vector2.ZERO if step < 0 else Vector2(sin(TAU * step / SIDES), cos(TAU * step / SIDES))
				tool.set_normal(Vector3(0, up, 0))
				tool.set_uv(Vector2(0.25 + face * 0.5 + way.x * 0.249 * up, 0.5 + way.y * 0.498))
				tool.add_vertex(Vector3(way.x * r, half * up, way.y * r))
	for i: int in SIDES:
		for corner: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0)]:
			var angle := TAU * (i + corner.x) / SIDES
			tool.set_normal(Vector3(sin(angle), 0, cos(angle)))
			tool.set_uv(Vector2(0.25, 0.5) + Vector2(sin(angle) * 0.24, cos(angle) * 0.48))
			tool.add_vertex(Vector3(sin(angle) * r, half * (1.0 if corner.y == 1 else -1.0), cos(angle) * r))
	_coin_mesh = tool.commit()
	return _coin_mesh
