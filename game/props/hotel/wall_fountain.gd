class_name HotelWallFountain
extends Prop
## The fountain under the grand stair. Coins thrown in stay there. After the
## third, one more falls that nobody threw.

const MOST := 40
const WATER := 0.4
const POOL := Vector3(0, WATER, 0.42)
const REACH := 14.0

var coins := 9
var thrown := 0

var _bed: Array[MeshInstance3D] = []
var _rings: Array[MeshInstance3D] = []
var _ages: Array[float] = [0.0, 0.33, 0.66]
var _splash: MeshInstance3D
var _water: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	for i: int in MOST:
		var spin := i * 2.399
		var away := 0.16 + 0.6 * fposmod(i * 0.618, 1.0)
		var coin := cylinder(0.012, 0.003, POOL + Vector3(cos(spin) * away, -0.055 + 0.002 * (i % 3), absf(sin(spin)) * away * 0.9 - 0.1), "hotel_gold" if i % 4 else "#b8b8b4 r0.3 m0.9")
		coin.rotation = Vector3(0.12 * (i % 3), 0, 0.1 * (i % 2))
		coin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bed.append(coin)
	for i: int in 4:
		var hoop := MeshInstance3D.new()
		var mesh := TorusMesh.new()
		mesh.inner_radius = 0.95
		mesh.outer_radius = 1.0
		mesh.rings = 40
		mesh.ring_segments = 3
		mesh.material = Blocks.material("#e4f2f4 r0.05 a0.6")
		hoop.mesh = mesh
		hoop.position = POOL + Vector3(0, 0.003, 0)
		hoop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(hoop)
		if i < 3:
			_rings.append(hoop)
		else:
			_splash = hoop
	_splash.hide()
	_water = loop("loop_hotel_fountain", POOL, -10.0, REACH)
	handle("Toss a coin", Vector3(1.5, 0.35, 0.75), POOL + Vector3(0, 0.15, 0.15), _toss)
	HotelPaper.every(self, 0.5, _look_after)
	_show()
	_look_after()


func capture() -> Variant:
	return {"coins": coins, "thrown": thrown}


func restore(state: Variant) -> void:
	coins = state.coins
	thrown = state.thrown
	_show()


func _show() -> void:
	for i: int in MOST:
		_bed[i].visible = i < coins


## The water only moves while somebody can see or hear it.
func _look_after() -> void:
	var near := HotelPaper.is_near(self, REACH)
	set_process(near)
	if near != _water.playing:
		_water.playing = near


func _process(delta: float) -> void:
	for i: int in 3:
		_ages[i] = fposmod(_ages[i] + delta * 0.5, 1.0)
		var wide := lerpf(0.05, 0.42, _ages[i])
		_rings[i].scale = Vector3(wide, 0.3, wide)
		_rings[i].transparency = _ages[i]


func _toss(player: Player) -> void:
	thrown += 1
	_drop(player.camera.global_position - player.camera.global_basis.y * 0.25)
	if thrown == 3:
		await get_tree().create_timer(7.0, false).timeout
		_drop(to_global(POOL + Vector3(0.15, 2.2, 0.3)), 0.25)


func _drop(from: Vector3, height := 0.45) -> void:
	var spot := POOL + Vector3(randf_range(-0.4, 0.4), 0, randf_range(0.05, 0.35))
	var coin := cylinder(0.012, 0.003, to_local(from), "hotel_gold")
	var start := coin.position
	sound("hotel_coin", spot, -4.0, randf_range(0.95, 1.08))
	var tween := create_tween()
	tween.tween_method(func(way: float) -> void:
		coin.position = start.lerp(spot, way) + Vector3.UP * sin(way * PI) * height
		coin.rotation.x = way * 21.0, 0.0, 1.0, 0.55)
	tween.tween_callback(func() -> void:
		coin.queue_free()
		coins = mini(coins + 1, MOST)
		_show()
		_splash.position = spot + Vector3(0, 0.004, 0)
		_splash.show())
	tween.tween_method(func(way: float) -> void:
		_splash.scale = Vector3(0.02 + way * 0.3, 0.3, 0.02 + way * 0.3)
		_splash.transparency = way, 0.0, 1.0, 0.9)
	tween.tween_callback(_splash.hide)
