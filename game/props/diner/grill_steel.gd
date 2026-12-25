class_name DinerGrillSteel
extends Node3D
## The flat top and everything that cooks on it. Its origin is the middle of the steel.
##
## Each piece is {"kind", "x", "z", "turn", "top", "bottom", "over", "melt", "flat", "flips"}.
## `top` and `bottom` are the food's own sides, and `over` says that its top is on the steel.
## `melt` is -1 without cheese. The front edge is cooler, for keeping things warm.

signal grew_smoky

const SIZE := Vector2(1.14, 0.62)
const MOST := 14
const CELLS := Vector2i(72, 40)
## Seconds until a side is just right.
const SECONDS: Dictionary[String, float] = {"patty": 11.0, "egg": 9.0, "bread": 8.0, "bun_bottom": 7.0, "bun_top": 7.0, "pancake": 9.0, "frank": 11.0, "onions": 11.0}
const REACH: Dictionary[String, float] = {"patty": 0.052, "egg": 0.047, "bread": 0.053, "bun_bottom": 0.055, "bun_top": 0.055, "pancake": 0.064, "frank": 0.045, "onions": 0.05}
const GREASY: Array[String] = ["patty", "frank", "onions", "egg"]
const DONE: Array = [[0.35, "raw"], [0.75, "nearly there"], [1.45, "just right"], [2.1, "well done"], [9.0, "burnt"]]

var heat := true
var pieces: Array[Dictionary] = []

var _nodes: Array[Node3D] = []
var _grease: Image
var _film: ImageTexture
var _paint: ShaderMaterial
var _smoke: MultiMesh
var _tick := 0.0
var _spread := 0.0
var _film_changed := false


func _init() -> void:
	name = "Steel"
	_grease = Image.create_empty(CELLS.x, CELLS.y, false, Image.FORMAT_L8)
	_film = ImageTexture.create_from_image(_grease)
	var sheet := PlaneMesh.new()
	sheet.size = SIZE
	_paint = ShaderMaterial.new()
	_paint.shader = preload("res://game/props/diner/grill_steel.gdshader")
	_paint.set_shader_parameter(&"grease", _film)
	sheet.material = _paint
	var top := MeshInstance3D.new()
	top.name = "Top"
	top.mesh = sheet
	top.position.y = 0.001
	top.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(top)
	add_child(_make_smoke())


func _make_smoke() -> MultiMeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.15, 0.42)
	quad.center_offset = Vector3(0, 0.21, 0)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://game/props/diner/grill_smoke.gdshader")
	quad.material = paint
	_smoke = MultiMesh.new()
	_smoke.transform_format = MultiMesh.TRANSFORM_3D
	_smoke.use_custom_data = true
	_smoke.mesh = quad
	_smoke.instance_count = MOST
	_smoke.visible_instance_count = 0
	_smoke.custom_aabb = AABB(Vector3(-0.8, 0, -0.5), Vector3(1.6, 0.6, 1.0))
	var made := MultiMeshInstance3D.new()
	made.name = "Smoke"
	made.multimesh = _smoke
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	made.visibility_range_end = 9.0
	return made


# --- What is where


static func is_for_steel(kind: String) -> bool:
	return SECONDS.has(kind)


func holds(at: Vector2) -> bool:
	return absf(at.x) < SIZE.x / 2.0 and absf(at.y) < SIZE.y / 2.0


## The piece under a point, or -1.
func under(at: Vector2) -> int:
	var best := -1
	var nearest := 0.0
	for i: int in pieces.size():
		var piece := pieces[i]
		var off := Vector2(at.x - float(piece.x), at.y - float(piece.z))
		if piece.kind == "frank":
			off.x *= 0.5
		var inside := float(REACH[piece.kind]) + 0.012 - off.length()
		if inside > nearest:
			nearest = inside
			best = i
	return best


## Somewhere free near a point, or Vector2.INF.
func room_for(kind: String, at: Vector2) -> Vector2:
	var reach := float(REACH[kind])
	var wide := 0.085 if kind == "frank" else reach
	var edge := SIZE / 2.0 - Vector2(wide, reach) - Vector2.ONE * 0.006
	for i: int in 160:
		var spot := (at + Vector2.from_angle(i * 2.39996) * 0.0125 * sqrt(i) * 1.6).clamp(-edge, edge)
		var is_free := true
		for piece: Dictionary in pieces:
			var off := Vector2(spot.x - float(piece.x), spot.y - float(piece.z))
			if kind == "frank" and piece.kind == "frank": # They lie side by side.
				if absf(off.x) < 0.17 and absf(off.y) < 0.031:
					is_free = false
			elif Vector2(off.x * (0.72 if "frank" in [kind, piece.kind] else 1.0), off.y).length() < (reach + float(REACH[piece.kind])) * 0.94:
				is_free = false
		if is_free:
			return spot
	return Vector2.INF


## How fast a place cooks. The front edge only keeps things warm.
func heat_at(z: float) -> float:
	return 0.0 if not heat else lerpf(1.08, 0.12, smoothstep(0.16, 0.27, z))


static func cooking_side(piece: Dictionary) -> String:
	return "top" if piece.over else "bottom"


static func word_for(done: float) -> String:
	for step: Array in DONE:
		if done < float(step[0]):
			return step[1]
	return "burnt"


# --- What a cook does


## Lays something down. False if there is no room.
func lay(food: Dictionary, at: Vector2, drop := 0.05) -> bool:
	var kind := String(food.kind)
	var spot := room_for(kind, at)
	if spot == Vector2.INF or pieces.size() >= MOST:
		return false
	var piece := {"kind": kind, "x": spot.x, "z": spot.y, "turn": float(food.get("turn", randf_range(-0.5, 0.5) if kind != "frank" else 0.0)), "top": float(food.get("top", 0.0)), "bottom": float(food.get("bottom", 0.0)),
			"over": bool(food.get("over", kind == "bun_bottom")), "melt": float(food.get("melt", -1.0)), "flat": float(food.get("flat", 0.0)), "flips": int(food.get("flips", 0))}
	pieces.append(piece)
	_nodes.append(_draw(piece))
	var node := _nodes[-1]
	node.position.y += drop
	create_tween().tween_property(node, "position:y", _home(piece).origin.y, 0.09).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_smudge(piece, 0.25 if kind in GREASY else 0.05, 26)
	return true


## Takes a piece off, for the spatula or the board.
func lift(i: int) -> Dictionary:
	var piece := pieces[i]
	pieces.remove_at(i)
	_nodes[i].queue_free()
	_nodes.remove_at(i)
	return piece


## Up, over and down again.
func flip(i: int) -> void:
	var piece := pieces[i]
	var node := _nodes[i]
	var from := node.transform
	piece.over = not piece.over
	piece.flips = int(piece.flips) + 1
	if piece.kind == "egg": # The yolk goes with it.
		piece.top = maxf(float(piece.top), 0.7)
	piece.turn = float(piece.turn) + randf_range(-0.25, 0.25) * float(piece.kind != "frank")
	var to := _home(piece)
	var high := 0.05 if piece.kind == "frank" else 0.17
	var axis := Vector3.RIGHT
	var flight := node.create_tween()
	flight.tween_method(func(t: float) -> void:
		var turned := Basis(axis, -PI * smoothstep(0.08, 0.9, t)) * from.basis
		var place := from.origin.lerp(to.origin, t) + Vector3.UP * (4.0 * t * (1.0 - t) * high)
		node.transform = Transform3D(turned, place), 0.0, 1.0, 0.3 if piece.kind == "frank" else 0.46)
	flight.tween_callback(func() -> void:
		node.transform = to
		_smudge(piece, 0.3 if piece.kind in GREASY else 0.04, 20))


## Presses a piece flat. It cooks faster and leaves its juice on the steel.
func press(i: int) -> void:
	var piece := pieces[i]
	var before := float(piece.flat)
	if piece.kind == "patty":
		piece.flat = minf(before + 0.5, 1.0)
		piece[cooking_side(piece)] = float(piece[cooking_side(piece)]) + 0.12 * float(before < 1.0)
	_smudge(piece, 0.5 if piece.kind in GREASY else 0.05, 40)
	var node := _nodes[i]
	var squash := node.create_tween()
	squash.tween_property(node, "scale", Vector3(1.05, 0.7, 1.05), 0.09)
	squash.tween_callback(func() -> void: _dress(node, piece))
	squash.tween_property(node, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Lays a slice of cheese on a piece. False if it cannot take one.
func add_cheese(i: int) -> bool:
	var piece := pieces[i]
	if float(piece.melt) >= 0.0 or piece.kind not in ["patty", "bread", "egg"]:
		return false
	piece.melt = 0.0
	_dress(_nodes[i], piece)
	return true


func has_cheese(i: int) -> bool:
	return float(pieces[i].melt) >= 0.0


## Scrapes along a stroke. Returns how much came off.
func scrape(from: Vector2, to: Vector2) -> float:
	var gone := 0.0
	var steps := maxi(ceili(from.distance_to(to) / 0.012), 1)
	for step: int in steps + 1:
		var at := (from.lerp(to, float(step) / steps) / SIZE + Vector2.ONE * 0.5) * Vector2(CELLS)
		for x: int in range(floori(at.x) - 2, floori(at.x) + 4):
			for y: int in range(floori(at.y) - 1, floori(at.y) + 2):
				if x >= 0 and y >= 0 and x < CELLS.x and y < CELLS.y:
					var was := _grease.get_pixel(x, y).r
					if was > 0.0:
						var left := maxf(was - 0.4, 0.0)
						gone += was - left
						_grease.set_pixel(x, y, Color(left, left, left))
	_film_changed = _film_changed or gone > 0.0
	_show_film()
	return gone


## How much grease there is, from 0 to 1.
func dirt() -> float:
	var total := 0
	for byte: int in _grease.get_data():
		total += byte
	return total / 255.0 / (CELLS.x * CELLS.y)


func _smudge(piece: Dictionary, amount: float, count: int) -> void:
	var reach := float(REACH[piece.kind]) + 0.012
	for i: int in count:
		var off := Vector2.from_angle(randf() * TAU) * sqrt(randf()) * reach
		if piece.kind == "frank":
			off *= Vector2(1.9, 0.5)
		var at := ((Vector2(float(piece.x), float(piece.z)) + off) / SIZE + Vector2.ONE * 0.5) * Vector2(CELLS)
		var x := clampi(floori(at.x), 0, CELLS.x - 1)
		var y := clampi(floori(at.y), 0, CELLS.y - 1)
		var now := minf(_grease.get_pixel(x, y).r + amount * randf_range(0.15, 0.4), 1.0)
		_grease.set_pixel(x, y, Color(now, now, now))
	_film_changed = true


func _show_film() -> void:
	if _film_changed:
		_film_changed = false
		_film.update(_grease)


# --- Looks


func _home(piece: Dictionary) -> Transform3D:
	var turned := Basis(Vector3.UP, float(piece.turn))
	var high := 0.002
	if piece.over:
		turned = turned * Basis(Vector3.RIGHT, PI)
		high += _thick(piece)
	return Transform3D(turned, Vector3(float(piece.x), high, float(piece.z)))


static func _thick(piece: Dictionary) -> float:
	match String(piece.kind):
		"patty": return 0.013 * (1.0 - 0.3 * float(piece.flat))
		"egg": return 0.0075
		"frank": return 0.026
		"onions": return 0.009
	return DinerGrillFood.height_of(piece.kind)


func _draw(piece: Dictionary) -> Node3D:
	var node := Node3D.new()
	add_child(node)
	_dress(node, piece)
	node.transform = _home(piece)
	return node


func _dress(node: Node3D, piece: Dictionary) -> void:
	for old: Node in node.get_children():
		old.free()
	dress(node, piece)


## Draws a piece, and its cheese on whichever side is up.
static func dress(node: Node3D, piece: Dictionary) -> void:
	var made := MeshInstance3D.new()
	made.name = "Food"
	made.mesh = DinerGrillFood.piece(piece.kind, 0.0, float(piece.get("flat", 0.0)))
	made.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	made.set_instance_shader_parameter(&"done", Vector2(float(piece.top), float(piece.bottom)))
	node.add_child(made)
	var melt := float(piece.get("melt", -1.0))
	if melt >= 0.0:
		var slice := MeshInstance3D.new()
		slice.name = "Cheese"
		slice.mesh = DinerGrillFood.piece("cheese", snappedf(melt, 0.1))
		slice.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		slice.set_instance_shader_parameter(&"done", Vector2(1, 1))
		node.add_child(slice)
		var high := _thick(piece)
		slice.transform = Transform3D(Basis(Vector3.RIGHT, PI) if piece.over else Basis.IDENTITY, Vector3(0, 0.0 if piece.over else high, 0))


# --- Time


func is_busy() -> bool:
	return heat and not pieces.is_empty()


## Cooks for some seconds, in small steps so that a long absence is fair.
func cook(delta: float) -> void:
	if not is_busy():
		return
	for piece: Dictionary in pieces:
		var side := cooking_side(piece)
		var done := float(piece[side])
		var rate := heat_at(float(piece.z)) / float(SECONDS[piece.kind]) * (1.0 + 0.25 * float(piece.flat))
		piece[side] = minf(done + delta * rate * (1.0 if done < 1.0 else 0.45), 3.0)
		if piece.kind == "egg" and not piece.over: # It sets from below.
			piece.top = minf(maxf(float(piece.top), minf(float(piece.bottom) * 0.8, 1.15)), 3.0)
		if float(piece.melt) >= 0.0:
			piece.melt = minf(float(piece.melt) + delta * heat_at(float(piece.z)) / 5.0, 1.0)
	_tick += delta
	if _tick < 0.12:
		return
	_spread += _tick
	_tick = 0.0
	if _spread > 0.5:
		_spread = 0.0
		for piece: Dictionary in pieces:
			if piece.kind in GREASY:
				_smudge(piece, 0.16, 5)
	_show_film()
	show_all()


func show_all() -> void:
	_paint.set_shader_parameter(&"heat", 1.0 if heat else 0.0)
	_smoke.visible_instance_count = pieces.size()
	var smoky := 0.0
	for i: int in pieces.size():
		var piece := pieces[i]
		var node := _nodes[i]
		var food := node.get_node(^"Food") as MeshInstance3D
		food.set_instance_shader_parameter(&"done", Vector2(float(piece.top), float(piece.bottom)))
		var now := heat_at(float(piece.z))
		food.set_instance_shader_parameter(&"hot", now if piece.kind in GREASY else 0.0)
		var slice := node.get_node_or_null(^"Cheese") as MeshInstance3D
		if slice != null:
			slice.mesh = DinerGrillFood.piece("cheese", snappedf(float(piece.melt), 0.1))
		var done := float(piece[cooking_side(piece)])
		var dark := smoothstep(1.3, 2.2, done)
		smoky += dark * now
		_smoke.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(float(piece.x), 0.012, float(piece.z))))
		_smoke.set_instance_custom_data(i, Color((lerpf(0.13, 0.7, dark) if done > 0.1 else 0.3) * now, dark, 0, 0))
	if smoky > 2.0:
		grew_smoky.emit()


func capture() -> Dictionary:
	return {"heat": heat, "pieces": pieces.duplicate(true), "grease": Marshalls.raw_to_base64(_grease.get_data().compress(FileAccess.COMPRESSION_DEFLATE))}


func restore(state: Dictionary) -> void:
	heat = bool(state.get("heat", true))
	while not pieces.is_empty():
		lift(0)
	for piece: Dictionary in state.get("pieces", []):
		if SECONDS.has(String(piece.get("kind", ""))):
			var here: Dictionary = piece.duplicate()
			here.over = bool(piece.over)
			here.flips = int(piece.get("flips", 0))
			pieces.append(here)
			_nodes.append(_draw(here))
	var film := Marshalls.base64_to_raw(String(state.get("grease", "")))
	if not film.is_empty():
		var bytes := film.decompress(CELLS.x * CELLS.y, FileAccess.COMPRESSION_DEFLATE)
		if bytes.size() == CELLS.x * CELLS.y:
			_grease.set_data(CELLS.x, CELLS.y, false, Image.FORMAT_L8, bytes)
			_film.update(_grease)
	show_all()
