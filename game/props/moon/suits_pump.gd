class_name MoonSuitsPump
extends MoonSuitsWorks
## A hand pump for the fuel cell's coolant. Six good strokes will do it.

const STROKE := 6.0 # Pounds

var _lever: Node3D
var _rod: Node3D
var _hand: Node3D
var _shown := 0.9
var _busy := false


func _ready() -> void:
	_hand = needle(Vector3(0, 1.38, 0.102), 0.12, "POUNDS")
	step_plate(2, Vector3(-0.14, 1.23, 0.102))
	tape("COOLANT", 0.024, Vector3(0.05, 1.23, 0.103))
	_rod = pivot(Vector3(0, 0.76, 0.34))
	cylinder(0.014, 0.24, Vector3(0, 0.02, 0), STEEL, _rod)
	rounded(Vector3(0.05, 0.14, 0.05), 0.012, Vector3(-0.09, 0.80, 0.34), SAGE_DARK)
	_lever = pivot(Vector3(-0.09, 0.88, 0.34))
	tube([Vector3(0, 0, 0), Vector3(0.09, 0.02, 0), Vector3(0.3, 0.05, 0.02), Vector3(0.52, 0.05, 0.05)], 0.014, STEEL, _lever)
	tube([Vector3(0.40, 0.05, 0.035), Vector3(0.56, 0.05, 0.055)], 0.021, ORANGE, _lever)
	handle("Pump", Vector3(0.6, 0.42, 0.34), Vector3(0.18, 0.93, 0.36), func(_player: Player) -> void: stroke())
	join()


func stroke() -> void:
	if _busy:
		return
	_busy = true
	sound("moon_suits_stroke", Vector3(0, 0.8, 0.4), -4.0, randf_range(0.96, 1.04))
	var tween := create_tween()
	tween.set_parallel()
	tween.tween_property(_lever, "rotation:z", 0.55, 0.32).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_rod, "position:y", 0.83, 0.32).set_trans(Tween.TRANS_SINE)
	tween.chain().tween_property(_lever, "rotation:z", -0.25, 0.34).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_rod, "position:y", 0.74, 0.34).set_trans(Tween.TRANS_SINE)
	tween.chain().tween_callback(func() -> void:
		_busy = false
		if board != null:
			var had := board.coolant
			board.add_coolant(STROKE)
			if had < MoonSuitsBoard.COOLANT and board.coolant >= MoonSuitsBoard.COOLANT:
				Captions.say(self, "Forty. That's plenty.")
			elif had >= 60.0:
				Captions.say(self, "Full. It is good exercise, though."))


func _on_power() -> void:
	set_process(true)


func _process(delta: float) -> void:
	if board == null:
		return
	var goal := board.coolant / 60.0
	_shown = lerpf(_shown, goal, 1.0 - exp(-5.0 * delta))
	point(_hand, _shown)
	if absf(_shown - goal) < 0.001:
		set_process(false)
