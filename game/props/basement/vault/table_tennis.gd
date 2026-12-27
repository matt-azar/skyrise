class_name VaultTableTennis
extends Prop
## Half a tennis table with its other half folded up behind it, to play alone. The
## ball obeys gravity, the table and the bat. The longest rally is painted above.
##
## The wall is at the origin and the player stands at +Z.

const BALL := 0.02
const TOP := 0.76
const WIDE := 0.7625 ## Half the table.
const NEAR := 1.49 ## The table's edge toward the player.
const LEAF := 0.12 ## The front of the upright half.
const HIGH := 2.13
const BAT_AT := 1.6
const BAT := 0.082
const REACH := 0.028 ## How far past the bat's edge a ball is still caught.
const FALL := 9.8
const LOW := Vector2(-1.05, 0.72)
const FAR := Vector2(1.05, 1.62)
const REST := Vector3(0.3, TOP + 0.012, 1.2)

var best := 0
var rally := 0

var ball_at := Vector3.ZERO
var ball_speed := Vector3.ZERO
var is_live := false
var bat := Vector2(0, 1.0)

var _station: PropStation
var _bat: Node3D
var _ball: MeshInstance3D
var _shade: MeshInstance3D # The ball mirrored in the table, right under it. A shadow is lost on the dark green.
var _count: Label3D
var _best: Label3D
var _moving := Vector2.ZERO
var _swing := 0.0
var _lost := 0.0
var _bounces := 0 # On the table since the bat last struck.


func _ready() -> void:
	remember()
	_bat = pivot(REST)
	_build_bat()
	_ball = ball(BALL, REST + Vector3(-0.2, BALL - 0.012, 0.05), "#f3efe4 r0.45")
	_shade = cylinder(BALL * 1.25, 0.0008, Vector3.ZERO, "#a9c4b6 r0.5 a0.5")
	_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shade.hide()
	_count = words("", 0.17, Vector3(0, HIGH - 0.24, LEAF + 0.004), Color("e6e4d8"), "sign")
	words("LONGEST RALLY", 0.1, Vector3(-0.12, HIGH + 0.115, LEAF + 0.002), Color("23281f"), "sign")
	_best = words("0", 0.13, Vector3(0.38, HIGH + 0.115, LEAF + 0.002), Color("8c1f18"), "sign")
	_station = station("Play table tennis", "Mouse  Move the bat      [Space]  Serve      [Esc]  Leave", Vector3(1.5, 0.34, 1.1), Vector3(0, TOP + 0.1, 0.92), Vector3(0, 1.52, 2.7), Vector3(0, 1.13, 0.1))
	_station.field_of_view = 56.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	Blocks.light_from_probes(self)
	_show()
	set_physics_process(false)


func capture() -> Variant:
	return best


func restore(state: Variant) -> void:
	best = int(state)
	_show()


func _begin() -> void:
	bat = Vector2(0, 1.0)
	rally = 0
	is_live = false
	_lost = 0.0
	_show()
	set_physics_process(true)


func _end() -> void:
	_finish_rally()
	is_live = false
	set_physics_process(false)
	_count.text = ""
	_shade.hide()
	_bat.transform = Transform3D(Basis.IDENTITY, REST)
	_ball.position = REST + Vector3(-0.2, BALL - 0.012, 0.05)


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_move((event as InputEventMouseMotion).screen_relative * Vector2(1, -1) * 0.0013 * Settings.mouse_sensitivity)
	elif event.is_action_pressed(&"fire") and _station.is_held() or event is InputEventMouseButton and event.is_pressed():
		serve()


func _move(by: Vector2) -> void:
	bat = (bat + by).clamp(LOW, FAR)
	_moving += by


func serve() -> void:
	if is_live:
		return
	rally = 0
	is_live = true
	_lost = 0.0
	ball_at = Vector3(bat.x, bat.y, BAT_AT - 0.03)
	_strike(Vector2.ZERO)


## Sends the ball from the bat to the upright half. Struck in the middle, it comes
## back within reach. `off` is how far from the middle the bat met it.
func _strike(off: Vector2) -> void:
	var seconds := maxf(0.34 - rally * 0.004, 0.2)
	var back := (1.02 - LEAF) / ((BAT_AT - LEAF) / seconds * 0.86) # Until it bounces on the table.
	var height := (TOP + BALL + back * ball_at.y / seconds + FALL / 2.0 * seconds * back + FALL / 2.0 * back * back) / (1.0 + back / seconds)
	var to := Vector2(ball_at.x * 0.45 + off.x * 5.0 + randfn(0.0, 0.05), height + off.y * 3.2)
	to.y = clampf(to.y, TOP - 0.1, HIGH + 0.2)
	ball_speed = Vector3((to.x - ball_at.x) / seconds, (to.y - ball_at.y) / seconds + FALL / 2.0 * seconds, -(BAT_AT - 0.03 - LEAF - BALL) / seconds)
	_bounces = 0
	_swing = 1.0
	sound("vault_pong_bat", ball_at, -4.0, randf_range(0.97, 1.03))


func _physics_process(delta: float) -> void:
	var stick := _station.stick()
	_move(Vector2(stick.x, -stick.y) * 1.7 * delta)
	if is_live or _lost > 0.0:
		for step: int in 8:
			_fly(delta / 8.0)
	else:
		ball_at = Vector3(bat.x - 0.15, bat.y - 0.04, BAT_AT - 0.05) # In the other hand.
	if _lost > 0.0:
		_lost -= delta
	_ball.position = ball_at
	_shade.visible = absf(ball_at.x) < WIDE and ball_at.z < NEAR and ball_at.y > TOP
	_shade.position = Vector3(ball_at.x, TOP + 0.0015, ball_at.z)
	_swing = move_toward(_swing, 0.0, delta * 5.0)
	_moving = _moving.lerp(Vector2.ZERO, 1.0 - exp(-14.0 * delta))
	var lean := clampf(bat.x * 0.7 + _moving.x * 2.0, -0.9, 0.9)
	_bat.position = Vector3(bat.x, bat.y, BAT_AT - sin(_swing * PI) * 0.16)
	_bat.basis = Basis(Vector3.BACK, -lean) * Basis(Vector3.RIGHT, PI / 2.0 - 0.12 - sin(_swing * PI) * 0.35)


func _fly(step: float) -> void:
	var before := ball_at
	ball_speed.y -= FALL * step
	ball_speed *= 1.0 - 0.05 * step * ball_speed.length()
	ball_at += ball_speed * step
	if absf(ball_at.x) < WIDE + BALL * 0.5 and ball_at.z < NEAR + BALL * 0.5 and before.y >= TOP + BALL and ball_at.y < TOP + BALL:
		ball_at.y = TOP + BALL
		ball_speed = Vector3(ball_speed.x * 0.94, -ball_speed.y * 0.88, ball_speed.z * 0.96)
		_bounces += 1
		sound("vault_pong_table", ball_at, -7.0, randf_range(0.97, 1.03))
		if _bounces > 2 and is_live:
			_lose()
	if ball_at.z < LEAF + BALL and ball_speed.z < 0.0:
		var is_leaf := absf(ball_at.x) < WIDE and ball_at.y > TOP and ball_at.y < HIGH
		ball_at.z = LEAF + BALL
		ball_speed = Vector3(ball_speed.x * 0.9, ball_speed.y * 0.95, -ball_speed.z * (0.86 if is_leaf else 0.5))
		sound("vault_pong_table", ball_at, -7.0 if is_leaf else -12.0, randf_range(0.86, 0.9))
	if ball_at.y < BALL:
		ball_at.y = BALL
		if ball_speed.y < -0.6:
			sound("vault_pong_table", ball_at, -14.0, 1.15)
		ball_speed = Vector3(ball_speed.x * 0.9, -ball_speed.y * 0.72 if ball_speed.y < -0.3 else 0.0, ball_speed.z * 0.9)
		if is_live:
			_lose()
	if is_live and before.z < BAT_AT and ball_at.z >= BAT_AT and ball_speed.z > 0.0:
		var off := Vector2(ball_at.x, ball_at.y) - bat
		if off.length() < BAT + REACH and _bounces > 0:
			ball_at.z = BAT_AT - 0.005
			rally += 1
			_strike(off.limit_length(BAT))
			_show()
		else:
			_lose()


func _lose() -> void:
	is_live = false
	_lost = 1.4
	_finish_rally()


func _finish_rally() -> void:
	if rally > best:
		best = rally
		Captions.say(self, "%d is the longest rally yet." % best if rally > 1 else "The ball came back once.")
		fact("vault_table_tennis")
	_show()


func _show() -> void:
	_count.text = str(rally) if _station.in_use() else ""
	_best.text = str(best)


## The bat lies flat, its blade at the origin and its handle toward +Z.
func _build_bat() -> void:
	var blade := PackedVector2Array()
	for i: int in 25:
		var turned := deg_to_rad(lerpf(-158.0, 158.0, i / 24.0))
		blade.append(Vector2(sin(turned) * 0.076, cos(turned) * 0.082))
	for pair: Array in [[0.007, 0.0, "#c79a62 r0.5"], [0.002, 0.0046, "#8c1f18 r0.85"], [0.002, -0.0046, "#8c1f18 r0.85"]]:
		var layer := part(Shapes.prism(blade, float(pair[0]), Blocks.material(pair[2] as String)), Vector3(0, float(pair[1]), 0), _bat)
		layer.rotation.x = -PI / 2.0
	rounded(Vector3(0.026, 0.022, 0.1), 0.008, Vector3(0, 0, 0.122), "#a8763f r0.5", _bat)
	box(Vector3(0.034, 0.008, 0.03), Vector3(0, 0, 0.078), "#b88850 r0.5", _bat)
	BarMesh.merge(_bat)
