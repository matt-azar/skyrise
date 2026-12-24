class_name TvFoleyProp
extends Prop
## One thing on the sound effects stage that makes a noise that is not its own.
## Anything can `strike` it: the player's hand, or the stage playing back a take.

const PIECES: Dictionary[String, Dictionary] = {
	"coconuts": {"prompt": "Clop the coconuts", "size": Vector3(0.34, 0.16, 0.2), "sound": "tv_foley_coconut", "db": -5.0},
	"washboard": {"prompt": "Scrape the washboard", "size": Vector3(0.34, 0.6, 0.12), "sound": "tv_foley_washboard", "db": -8.0},
	"whistle": {"prompt": "Blow the slide whistle", "size": Vector3(0.4, 0.1, 0.14), "sound": "tv_foley_whistle", "db": -14.0},
	"bicycle": {"prompt": "Ring the bicycle bell", "size": Vector3(0.44, 0.24, 0.2), "sound": "tv_foley_bicycle", "db": -10.0},
	"bell": {"prompt": "Tap the desk bell", "size": Vector3(0.16, 0.14, 0.16), "sound": "tv_foley_bell", "db": -5.0},
	"keys": {"prompt": "Shake the keys", "size": Vector3(0.16, 0.24, 0.14), "sound": "tv_foley_keys", "db": -7.0},
	"chains": {"prompt": "Rattle the chains", "size": Vector3(0.6, 0.9, 0.2), "sound": "tv_foley_chains", "db": -6.0},
	"shoes": {"prompt": "Walk the shoes", "size": Vector3(0.34, 0.18, 0.32), "sound": "tv_foley_shoe", "db": -3.0},
	"door": {"prompt": "Slam the little door", "size": Vector3(0.28, 0.42, 0.18), "sound": "tv_foley_door", "db": 0.0},
	"bowl": {"prompt": "Splash the water", "size": Vector3(0.34, 0.16, 0.34), "sound": "tv_foley_splash", "db": -4.0},
	"sheet": {"prompt": "Shake the thunder sheet", "size": Vector3(0.36, 0.5, 0.12), "sound": "tv_foley_thunder_small", "db": 0.0},
	"rain": {"prompt": "Tip the rain box", "size": Vector3(0.62, 0.24, 0.3), "sound": "", "db": -8.0},
	"cellophane": {"prompt": "Crackle the cellophane", "size": Vector3(0.36, 0.2, 0.3), "sound": "", "db": -4.0},
	"metronome": {"prompt": "Start the metronome", "size": Vector3(0.16, 0.28, 0.16), "sound": "", "db": -6.0},
	"gong": {"prompt": "Strike the gong", "size": Vector3(1.0, 1.2, 0.3), "sound": "tv_foley_gong", "db": -2.0},
	"car_door": {"prompt": "Slam the car door", "size": Vector3(1.0, 1.1, 0.3), "sound": "tv_foley_car_door", "db": 0.0},
	"tank": {"prompt": "Splash in the tank", "size": Vector3(1.0, 0.4, 0.6), "sound": "tv_foley_splash", "db": 0.0},
	"thunder": {"prompt": "Shake the thunder sheet", "size": Vector3(1.0, 1.9, 0.24), "sound": "tv_foley_thunder", "db": 2.0},
}

@export var piece := "coconuts"

var handle_node: Interactable
var struck := 0

var _move: Node3D
var _middle := Vector3.ZERO
var _tween: Tween
var _loop: AudioStreamPlayer3D
var _left := 0.0
var _running := false
var _beat := 0
var _clock := 0.0
var _water: MeshInstance3D


static func make(new_piece: String) -> TvFoleyProp:
	var made := TvFoleyProp.new()
	made.piece = new_piece
	return made


func _ready() -> void:
	_move = pivot(Vector3.ZERO)
	_build()
	TvWeld.all(self, [_water])
	var about := PIECES[piece]
	if _middle == Vector3.ZERO:
		_middle = Vector3(0, (about.size as Vector3).y / 2.0, 0)
	handle_node = handle(about.prompt, about.size, _middle, func(_player: Player) -> void: strike())


func strike(strength := 1.0) -> void:
	struck += 1
	var about := PIECES[piece]
	if not String(about.sound).is_empty():
		sound(about.sound, _middle, float(about.db) + linear_to_db(clampf(strength, 0.2, 1.0)), randf_range(0.95, 1.05))
	if piece == "metronome":
		_running = not _running
		_clock = 0.0
		_beat = 0
		handle_node.prompt = "Stop the metronome" if _running else "Start the metronome"
		return
	if _loop != null:
		_left = 2.4
		if not _loop.playing:
			_loop.play()
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	if piece in ["door", "car_door"]:
		var wide := 0.45 if piece == "car_door" else 0.9
		_move.rotation.y = 0.0
		_tween.tween_property(_move, "rotation:y", wide, 0.05)
		_tween.tween_property(_move, "rotation:y", 0.0, 0.09)
		_tween.tween_property(_move, "rotation:y", wide * 0.12, 0.05)
		_tween.tween_property(_move, "rotation:y", 0.0, 0.08)
	else:
		_tween.tween_method(_shake, 0.0, 1.0, 2.4 if piece in ["gong", "thunder", "rain", "chains"] else 0.55)


## How the thing moves after a strike, with `part` running from 0 to 1.
func _shake(part_done: float) -> void:
	var fade := pow(1.0 - part_done, 2.0)
	match piece:
		"coconuts", "shoes":
			for i: int in _move.get_child_count():
				(_move.get_child(i) as Node3D).position.y = maxf(sin(part_done * PI * 2.0 - i * PI), 0.0) * 0.045 * (1.0 if part_done < 1.0 else 0.0)
		"bell", "bicycle":
			_move.position.y = -0.008 * maxf(1.0 - part_done * 6.0, 0.0)
			_move.rotation.z = sin(part_done * 60.0) * 0.012 * fade
		"keys":
			_move.rotation = Vector3(sin(part_done * 31.0) * 0.35, 0, sin(part_done * 43.0) * 0.4) * fade
		"chains":
			for i: int in _move.get_child_count():
				(_move.get_child(i) as Node3D).rotation = Vector3(sin(part_done * 26.0 + i * 1.7) * 0.12, 0, sin(part_done * 21.0 + i) * 0.09) * fade
		"thunder", "sheet":
			_move.rotation = Vector3(sin(part_done * (62.0 if piece == "thunder" else 24.0)) * 0.13, sin(part_done * 37.0) * 0.05, 0) * fade
		"gong":
			_move.rotation.x = sin(part_done * 26.0) * 0.09 * fade
		"rain":
			_move.rotation.z = sin(part_done * TAU) * 0.32
		"bowl", "tank":
			_water.scale.y = 1.0 + absf(sin(part_done * 22.0)) * 2.0 * fade
			_water.rotation = Vector3(sin(part_done * 30.0) * 0.05, 0, cos(part_done * 26.0) * 0.05) * fade
		"washboard":
			_move.position.y = sin(part_done * TAU * 2.0) * 0.1 * fade
		"whistle":
			_move.position.x = sin(part_done * PI) * 0.07
		"cellophane":
			_move.scale = Vector3.ONE + Vector3(sin(part_done * 60.0), -absf(sin(part_done * 47.0)), cos(part_done * 53.0)) * 0.14 * fade


func _process(delta: float) -> void:
	if _loop != null and _loop.playing:
		_left -= delta
		_loop.volume_db = float(PIECES[piece].db) + linear_to_db(clampf(_left, 0.001, 1.0))
		if _left <= 0.0:
			_loop.stop()
	if _running:
		_clock += delta
		_move.rotation.z = cos(_clock * PI / 0.6) * 0.42
		if int(_clock / 0.6) != _beat:
			_beat = int(_clock / 0.6)
			sound("tv_foley_tick", _middle, -6.0, 1.0 if _beat % 4 != 0 else 1.12)


func _build() -> void:
	match piece:
		"coconuts":
			for side: float in [-1.0, 1.0]:
				var half := pivot(Vector3(side * 0.085, 0, 0), _move)
				lathe([Vector2(0.0, 0.085), Vector2(0.035, 0.08), Vector2(0.06, 0.055), Vector2(0.068, 0.0), Vector2(0.06, 0.0), Vector2(0.052, 0.05), Vector2(0.0, 0.075)], Vector3.ZERO, "#5a3b22 r0.95", half)
				tube([Vector3(-0.03, 0.075, 0), Vector3(0, 0.1, 0), Vector3(0.03, 0.075, 0)], 0.007, "#c9652a r0.6", half)
		"washboard":
			_board(Vector3(0.3, 0.56, 0.026))
			_middle = Vector3(0, 0.29, 0.02)
			for side: float in [-1.0, 1.0]:
				ball(0.017, Vector3(side * 0.03, 0.36, 0.04), "#b08a45 r0.3 m1", _move)
		"whistle":
			for side: float in [-1.0, 1.0]:
				rounded(Vector3(0.02, 0.05, 0.06), 0.006, Vector3(side * 0.1, 0.025, 0), "wood")
			_flat_tube(0.016, 0.26, Vector3(0, 0.055, 0), "#e2d8c2 r0.2", self)
			_flat_tube(0.017, 0.02, Vector3(0.12, 0.055, 0), "#c9652a r0.3", self)
			rounded(Vector3(0.05, 0.02, 0.026), 0.008, Vector3(-0.15, 0.056, 0), "#14213d r0.3")
			_flat_tube(0.004, 0.12, Vector3(0.17, 0.055, 0), "chrome", _move)
			ball(0.013, Vector3(0.235, 0.055, 0), "#c9652a r0.3", _move)
			_middle = Vector3(0.02, 0.05, 0)
		"bicycle":
			rounded(Vector3(0.12, 0.025, 0.14), 0.01, Vector3(0, 0.0125, 0), "walnut")
			cylinder(0.012, 0.13, Vector3(0, 0.08, 0), "chrome")
			tube([Vector3(-0.17, 0.12, 0.09), Vector3(-0.15, 0.14, 0.03), Vector3(-0.08, 0.145, 0), Vector3(0.08, 0.145, 0), Vector3(0.15, 0.14, 0.03), Vector3(0.17, 0.12, 0.09)], 0.011, "chrome")
			for side: float in [-1.0, 1.0]:
				tube([Vector3(side * 0.169, 0.122, 0.085), Vector3(side * 0.155, 0.1, 0.16)], 0.016, "#14213d r0.6")
			lathe([Vector2(0.036, 0), Vector2(0.038, 0.008), Vector2(0.03, 0.026), Vector2(0.012, 0.034), Vector2(0, 0.035)], Vector3(0.05, 0.165, 0.0), "chrome", _move)
			rounded(Vector3(0.012, 0.006, 0.04), 0.002, Vector3(0.05, 0.165, 0.05), "#c9652a r0.3", _move)
		"bell":
			cylinder(0.052, 0.014, Vector3(0, 0.007, 0), "walnut")
			lathe([Vector2(0.046, 0), Vector2(0.048, 0.004), Vector2(0.042, 0.026), Vector2(0.024, 0.042), Vector2(0, 0.046)], Vector3(0, 0.016, 0), "#b08a45 r0.18 m1", _move)
			cylinder(0.006, 0.02, Vector3(0, 0.07, 0), "#b08a45 r0.2 m1", _move)
		"keys":
			rounded(Vector3(0.1, 0.02, 0.1), 0.006, Vector3(0, 0.01, 0), "walnut")
			tube([Vector3(0, 0.01, -0.03), Vector3(0, 0.2, -0.03), Vector3(0, 0.23, -0.01), Vector3(0, 0.22, 0.02)], 0.005, "#b08a45 r0.3 m1")
			_move.position = Vector3(0, 0.215, 0.02)
			var ring := TorusMesh.new()
			ring.inner_radius = 0.022
			ring.outer_radius = 0.026
			ring.material = Blocks.material("chrome")
			part(ring, Vector3(0, -0.022, 0), _move).rotation.x = PI / 2.0
			for i: int in 6:
				var key := pivot(Vector3(0, -0.044, 0), _move)
				key.rotation = Vector3((i % 3 - 1) * 0.2, 0, (i - 2.5) * 0.2)
				var tint: String = ["#b08a45 r0.3 m1", "chrome", "#c08a50 r0.35 m1"][i % 3]
				part(Shapes.sphere(Vector3(0.022, 0.024, 0.003), Blocks.material(tint), 12), Vector3(0, -0.012, 0), key)
				box(Vector3(0.005, 0.055, 0.0025), Vector3(0, -0.045, 0), tint, key)
				box(Vector3(0.012, 0.012, 0.0025), Vector3(0.007, -0.064, 0), tint, key)
		"shoes":
			rounded(Vector3(0.32, 0.026, 0.3), 0.006, Vector3(0, 0.013, 0), "wood")
			for side: float in [-1.0, 1.0]:
				var shoe := pivot(Vector3(side * 0.07, 0, 0), _move)
				rounded(Vector3(0.08, 0.014, 0.25), 0.006, Vector3(0, 0.034, 0), "#1a1410 r0.6", shoe)
				part(Shapes.sphere(Vector3(0.08, 0.08, 0.15), Blocks.material("#3a2014 r0.15"), 16), Vector3(0, 0.055, 0.055), shoe)
				rounded(Vector3(0.072, 0.065, 0.13), 0.02, Vector3(0, 0.074, -0.055), "#3a2014 r0.15", shoe)
				rounded(Vector3(0.048, 0.004, 0.09), 0.0015, Vector3(0, 0.107, -0.055), "#121316 r0.9", shoe)
		"door":
			rounded(Vector3(0.28, 0.02, 0.16), 0.006, Vector3(0, 0.01, 0), "walnut")
			for side: float in [-1.0, 1.0]:
				rounded(Vector3(0.03, 0.38, 0.05), 0.005, Vector3(side * 0.115, 0.2, 0), "#e2d8c2 r0.4")
			rounded(Vector3(0.26, 0.03, 0.05), 0.005, Vector3(0, 0.4, 0), "#e2d8c2 r0.4")
			_move.position = Vector3(-0.098, 0.02, 0)
			_door_leaf(_move, Vector3(0.196, 0.36, 0.022), "#2f6f73 r0.4")
		"bowl":
			lathe([Vector2(0, 0), Vector2(0.07, 0), Vector2(0.075, 0.012), Vector2(0.14, 0.09), Vector2(0.155, 0.115), Vector2(0.147, 0.115), Vector2(0.13, 0.085), Vector2(0.06, 0.02), Vector2(0, 0.018)], Vector3.ZERO, "#e2d8c2 r0.15")
			lathe([Vector2(0.1475, 0.098), Vector2(0.1535, 0.108)], Vector3.ZERO, "#c9652a r0.2")
			_water = cylinder(0.131, 0.004, Vector3(0, 0.086, 0), "#7fb0ba r0.04 a0.72")
		"sheet":
			for side: float in [-1.0, 1.0]:
				tube([Vector3(side * 0.15, 0.0, 0.06), Vector3(side * 0.15, 0.03, 0), Vector3(side * 0.15, 0.48, 0)], 0.008, "#14213d r0.3")
			tube([Vector3(-0.15, 0.48, 0), Vector3(0.15, 0.48, 0)], 0.008, "#14213d r0.3")
			tube([Vector3(-0.15, 0.0, 0.06), Vector3(-0.15, 0.0, -0.06), Vector3(0.15, 0.0, -0.06), Vector3(0.15, 0.0, 0.06)], 0.008, "#14213d r0.3")
			_move.position = Vector3(0, 0.46, 0)
			_tin(Vector2(0.25, 0.38))
			_middle = Vector3(0, 0.25, 0)
		"rain":
			for side: float in [-1.0, 1.0]:
				rounded(Vector3(0.03, 0.12, 0.2), 0.008, Vector3(side * 0.18, 0.06, 0), "walnut")
			_move.position = Vector3(0, 0.14, 0)
			rounded(Vector3(0.58, 0.02, 0.24), 0.006, Vector3(0, -0.04, 0), "wood", _move)
			for side: float in [-1.0, 1.0]:
				rounded(Vector3(0.58, 0.09, 0.016), 0.005, Vector3(0, -0.01, side * 0.115), "wood", _move)
				rounded(Vector3(0.016, 0.09, 0.24), 0.005, Vector3(side * 0.285, -0.01, 0), "#c9652a r0.6", _move)
			box(Vector3(0.55, 0.002, 0.215), Vector3(0, 0.028, 0), "#b9c4c6 r0.6 a0.3", _move)
			for i: int in 60: # Dried peas.
				ball(0.0075, Vector3(sin(i * 12.99) * 0.25, -0.022, sin(i * 78.23) * 0.095), "#c79a3a r0.8", _move)
			_loop = loop("loop_tv_foley_rain", Vector3(0, 0.15, 0))
		"cellophane":
			rounded(Vector3(0.3, 0.035, 0.24), 0.014, Vector3(0, 0.0175, 0), "#14213d r0.5")
			_move.position.y = 0.035
			for i: int in 15:
				var crease := part(Shapes.prism(PackedVector2Array([Vector2(-0.05, 0), Vector2(0.03, 0.01), Vector2(0.055, 0.06), Vector2(0.0, 0.1), Vector2(-0.045, 0.05)]), 0.001,
						Blocks.material(["#e07a2c r0.05 a0.5", "#e8c070 r0.05 a0.4", "#e8ecec r0.03 a0.35"][i % 3])), Vector3(sin(i * 2.4) * 0.075, 0.0, cos(i * 2.4) * 0.055), _move)
				crease.rotation = Vector3(sin(i * 5.1) * 0.7, i * 1.3, cos(i * 3.7) * 0.6)
			_loop = loop("loop_tv_foley_fire", Vector3(0, 0.1, 0))
		"metronome":
			part(Shapes.prism(PackedVector2Array([Vector2(-0.065, 0), Vector2(0.065, 0), Vector2(0.03, 0.23), Vector2(-0.03, 0.23)]), 0.09, Blocks.material("walnut")), Vector3(0, 0.012, -0.01))
			rounded(Vector3(0.15, 0.014, 0.12), 0.005, Vector3(0, 0.007, 0), "walnut")
			part(Shapes.prism(PackedVector2Array([Vector2(-0.045, 0.01), Vector2(0.045, 0.01), Vector2(0.022, 0.2), Vector2(-0.022, 0.2)]), 0.002, Blocks.material("#e2d8c2 r0.5")), Vector3(0, 0.022, 0.0365))
			_move.position = Vector3(0, 0.05, 0.045)
			box(Vector3(0.0035, 0.19, 0.002), Vector3(0, 0.095, 0), "chrome", _move)
			rounded(Vector3(0.022, 0.018, 0.01), 0.003, Vector3(0, 0.13, 0.002), "#b08a45 r0.3 m1", _move)
		"gong":
			for side: float in [-1.0, 1.0]:
				rounded(Vector3(0.05, 1.5, 0.05), 0.012, Vector3(side * 0.48, 0.75, 0), "walnut")
				rounded(Vector3(0.06, 0.05, 0.5), 0.015, Vector3(side * 0.48, 0.025, 0), "walnut")
			rounded(Vector3(1.12, 0.06, 0.06), 0.015, Vector3(0, 1.52, 0), "walnut")
			_move.position = Vector3(0, 1.5, 0)
			for side: float in [-1.0, 1.0]:
				tube([Vector3(side * 0.16, 0, 0), Vector3(side * 0.2, -0.27, 0)], 0.004, "#d9cfb8 r0.9", _move)
			var disc := lathe([Vector2(0, 0.0), Vector2(0.36, -0.006), Vector2(0.37, -0.05), Vector2(0.38, -0.05), Vector2(0.375, 0.0), Vector2(0.33, 0.012), Vector2(0.11, 0.026), Vector2(0.07, 0.044), Vector2(0, 0.05)], Vector3(0, -0.62, 0), "#b08a45 r0.28 m1", _move)
			disc.rotation.x = PI / 2.0
			var mallet := pivot(Vector3(0.52, 1.1, 0.06))
			mallet.rotation.z = 0.05
			cylinder(0.01, 0.4, Vector3(0, 0, 0), "wood", mallet)
			part(Shapes.sphere(Vector3(0.1, 0.08, 0.1), Blocks.material("#c9652a r0.95")), Vector3(0, 0.21, 0), mallet)
			_middle = Vector3(0, 0.9, 0)
			_block(Vector3(1.1, 1.5, 0.3))
		"car_door":
			for side: float in [-1.0, 1.0]:
				rounded(Vector3(0.06, 0.06, 0.5), 0.01, Vector3(side * 0.42, 0.03, 0), "metal_dark")
			rounded(Vector3(0.07, 1.25, 0.09), 0.012, Vector3(-0.55, 0.64, 0), "metal_dark")
			rounded(Vector3(0.07, 1.25, 0.09), 0.012, Vector3(0.55, 0.64, 0), "metal_dark")
			rounded(Vector3(1.15, 0.07, 0.09), 0.012, Vector3(0, 0.22, 0), "metal_dark")
			_move.position = Vector3(-0.5, 0, 0.02)
			rounded(Vector3(1.0, 0.5, 0.11), 0.05, Vector3(0.5, 0.52, 0.02), "#c9652a r0.15 m0.2", _move)
			rounded(Vector3(1.0, 0.03, 0.125), 0.012, Vector3(0.5, 0.6, 0.02), "chrome", _move)
			tube([Vector3(0.03, 0.75, 0.02), Vector3(0.3, 1.2, 0.0), Vector3(0.95, 1.22, 0.0), Vector3(0.97, 0.75, 0.02)], 0.018, "chrome", _move)
			part(Shapes.prism(PackedVector2Array([Vector2(0.05, 0.76), Vector2(0.31, 1.19), Vector2(0.94, 1.21), Vector2(0.96, 0.76)]), 0.006, Blocks.material("#a8c0c4 r0.03 a0.25")), Vector3.ZERO, _move)
			rounded(Vector3(0.14, 0.03, 0.03), 0.012, Vector3(0.84, 0.69, 0.09), "chrome", _move)
			part(Shapes.sphere(Vector3(0.13, 0.09, 0.05), Blocks.material("chrome"), 16), Vector3(0.12, 0.82, 0.08), _move)
			_middle = Vector3(0, 0.75, 0)
			_block(Vector3(1.15, 1.25, 0.3))
		"tank":
			for side: float in [-1.0, 1.0]:
				rounded(Vector3(1.1, 0.5, 0.03), 0.01, Vector3(0, 0.42, side * 0.3), "wood")
				rounded(Vector3(0.03, 0.5, 0.6), 0.01, Vector3(side * 0.54, 0.42, 0), "wood")
			for i: int in 3:
				rounded(Vector3(1.106, 0.035, 0.634), 0.008, Vector3(0, 0.42 + i * 0.05, 0), ["#2f6f73 r0.4", "#c79a3a r0.4", "#c9652a r0.4"][i])
			for x: float in [-0.48, 0.48]:
				for z: float in [-0.25, 0.25]:
					rounded(Vector3(0.06, 0.2, 0.06), 0.01, Vector3(x, 0.1, z), "walnut")
			box(Vector3(1.05, 0.02, 0.57), Vector3(0, 0.21, 0), "#1c2a30 r0.6")
			_water = box(Vector3(1.05, 0.01, 0.57), Vector3(0, 0.58, 0), "#5f98a4 r0.03 a0.8")
			_middle = Vector3(0, 0.66, 0)
			_block(Vector3(1.12, 0.68, 0.64))
		"chains":
			for side: float in [-1.0, 1.0]:
				rounded(Vector3(0.04, 1.5, 0.04), 0.01, Vector3(side * 0.36, 0.75, 0), "metal_dark")
				rounded(Vector3(0.05, 0.04, 0.46), 0.01, Vector3(side * 0.36, 0.02, 0), "metal_dark")
			rounded(Vector3(0.78, 0.04, 0.04), 0.01, Vector3(0, 1.5, 0), "metal_dark")
			for strand: int in 5:
				var chain := pivot(Vector3((strand - 2) * 0.12, 1.48, 0), _move)
				var tool := SurfaceTool.new()
				tool.begin(Mesh.PRIMITIVE_TRIANGLES)
				tool.set_material(Blocks.material(["chrome", "#b08a45 r0.3 m1", "#5b5e63 r0.35 m0.9"][strand % 3]))
				var link := TorusMesh.new()
				link.inner_radius = 0.012
				link.outer_radius = 0.02
				link.rings = 10
				link.ring_segments = 6
				for i: int in 20 + (strand * 7) % 5:
					tool.append_from(Shapes.loose(link), 0, Transform3D(Basis.from_euler(Vector3(PI / 2.0, 0, 0)).rotated(Vector3.UP, i % 2 * PI / 2.0).scaled(Vector3(1, 1.4, 1)), Vector3(0, -0.02 - i * 0.043, 0)))
				part(tool.commit(), Vector3.ZERO, chain)
			_middle = Vector3(0, 1.05, 0)
			_block(Vector3(0.78, 1.5, 0.3))
		"thunder":
			for side: float in [-1.0, 1.0]:
				rounded(Vector3(0.05, 2.35, 0.05), 0.01, Vector3(side * 0.62, 1.175, 0), "#14213d r0.3")
				rounded(Vector3(0.06, 0.05, 0.7), 0.015, Vector3(side * 0.62, 0.025, 0), "#14213d r0.3")
			rounded(Vector3(1.32, 0.05, 0.05), 0.01, Vector3(0, 2.35, 0), "#14213d r0.3")
			_move.position = Vector3(0, 2.3, 0)
			_tin(Vector2(1.0, 1.75))
			for side: float in [-1.0, 1.0]:
				rounded(Vector3(0.1, 0.03, 0.05), 0.012, Vector3(side * 0.3, -1.82, 0), "wood", _move)
			_middle = Vector3(0, 1.35, 0)
			_block(Vector3(1.3, 2.3, 0.3))


func _block(size: Vector3) -> void:
	Blocks.add_shape(self, "Solid", size, Vector3(0, size.y / 2.0, 0))


func _flat_tube(radius: float, long: float, at: Vector3, tint: String, on: Node3D) -> void:
	cylinder(radius, long, at, tint, on).rotation.z = PI / 2.0


## A sheet of thin metal hung from its top edge, slightly bowed.
func _tin(size: Vector2) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material("#b4bcc2 r0.22 m1"))
	const STEPS := 14
	for i: int in STEPS:
		for face: float in [-1.0, 1.0]:
			var corners: Array[Vector3] = []
			var normals: Array[Vector3] = []
			for step: Vector2 in [Vector2(-0.5, i), Vector2(0.5, i), Vector2(0.5, i + 1), Vector2(-0.5, i + 1)]:
				var down := step.y / STEPS
				corners.append(Vector3(step.x * size.x, -down * size.y - 0.04, sin(down * 9.0) * 0.012 + step.x * 0.01 + face * 0.0006))
				normals.append(Vector3(0, cos(down * 9.0) * 0.06, 1.0).normalized() * face)
			Shapes._quad(tool, corners, normals)
	part(tool.commit(), Vector3.ZERO, _move)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * size.x * 0.4, 0.0, 0), Vector3(side * size.x * 0.4, -0.06, 0)], 0.004, "#d9cfb8 r0.9", _move)


func _board(size: Vector3) -> void:
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.03, size.y, size.z), 0.006, Vector3(side * (size.x / 2.0 - 0.015), size.y / 2.0, 0), "wood")
	for at: float in [0.1, size.y - 0.09, size.y - 0.015]:
		rounded(Vector3(size.x, 0.03, size.z), 0.006, Vector3(0, at, 0), "wood")
	box(Vector3(size.x - 0.06, size.y - 0.2, 0.006), Vector3(0, size.y / 2.0 + 0.0, 0), "#8a949a r0.3 m1")
	for i: int in 16:
		_flat_tube(0.006, size.x - 0.07, Vector3(0, 0.13 + i * (size.y - 0.25) / 15.0, 0.004), "chrome", self)
	words("STAY WITH US", 0.026, Vector3(0, size.y - 0.052, 0.004), Color("#c9652a"), "round")


## A panelled leaf with a knob, hinged on its left edge.
func _door_leaf(on: Node3D, size: Vector3, tint: String) -> void:
	rounded(size, 0.004, Vector3(size.x / 2.0, size.y / 2.0, 0), tint, on)
	for row: int in 2:
		rounded(Vector3(size.x * 0.66, size.y * 0.33, size.z + 0.008), 0.004, Vector3(size.x / 2.0, size.y * (0.27 + row * 0.45), 0), tint, on)
	for face: float in [-1.0, 1.0]:
		ball(minf(size.x * 0.05, 0.02), Vector3(size.x * 0.89, size.y * 0.48, face * (size.z / 2.0 + 0.012)), "#b08a45 r0.2 m1", on)
