class_name CasinoShowTape
extends Prop
## The orchestra's tape machine. It plays each number alone, and once the player has run the
## show it can run the whole evening by itself, to be watched from a seat.
##
## The front is at +Z.

var chosen := 0

var _reels: Array[Node3D] = []
var _label: Label3D
var _play: Interactable
var _lamp: MeshInstance3D


func _ready() -> void:
	remember()
	for i: int in 2:
		var reel := pivot(Vector3(-0.17 + i * 0.34, 1.32, 0.245))
		var turned := pivot(Vector3.ZERO, reel)
		turned.rotation.x = PI / 2.0
		cylinder(0.145, 0.008, Vector3.ZERO, "chrome", turned)
		cylinder(0.12, 0.016, Vector3.ZERO, "#4a2a1c r0.4", turned)
		cylinder(0.045, 0.024, Vector3.ZERO, "#ecdcb6 r0.4", turned)
		for s: int in 3:
			var spoke := box(Vector3(0.018, 0.006, 0.1), Vector3(0, 0.012, 0.09).rotated(Vector3.UP, TAU * s / 3.0), "chrome", turned)
			spoke.rotation.y = TAU * s / 3.0
		_reels.append(reel)
	_label = words("", 0.034, Vector3(0, 1.07, 0.253), Color("ffe2a4"), "sign_light")
	_lamp = ball(0.013, Vector3(0.26, 0.985, 0.25), "#4a3820 r0.4")
	_play = handle("Play the tape", Vector3(0.6, 0.36, 0.1), Vector3(0, 1.32, 0.27), func(_player: Player) -> void: play())
	handle("Wind to the next number", Vector3(0.6, 0.18, 0.08), Vector3(0, 1.03, 0.27), func(_player: Player) -> void: wind())
	for i: int in 5:
		rounded(Vector3(0.05, 0.022, 0.02), 0.006, Vector3(-0.2 + i * 0.07, 0.985, 0.25), ["#ecdcb6 r0.4", "#ecdcb6 r0.4", "#2fa39b r0.4", "#c8452f r0.4", "#17130f r0.5"][i])
	set_process(false)
	FloorManager.when_complete(_show)


func capture() -> Dictionary:
	return {"chosen": chosen}


func restore(state: Dictionary) -> void:
	chosen = clampi(int(state.get("chosen", 0)), 0, 3)
	FloorManager.when_complete(_show)


func play() -> void:
	var stage := CasinoShowStage.of(self)
	sound("office80_tape_key", Vector3(0, 1.0, 0.25), -8.0)
	if stage.is_on():
		Captions.say(self, "The tape can't be stopped during the show.")
	elif stage.is_playing():
		stage.stop_music()
	elif chosen == 3:
		stage.begin(false)
		Captions.say(self, "The show begins in a few seconds.")
	else:
		stage.play_number(chosen)
	set_process(true)
	_show()


func wind() -> void:
	var stage := CasinoShowStage.of(self)
	if stage.is_on():
		return
	stage.stop_music()
	chosen = (chosen + 1) % (4 if Casino.has_star(self, "show") else 3)
	sound("office80_tape_load", Vector3(0, 1.3, 0.25), -10.0)
	if chosen == 0 and not Casino.has_star(self, "show"):
		Captions.say(self, "The reel for the whole show can be played after you have run the show from the desk.")
	_show()


func _process(delta: float) -> void:
	var stage := CasinoShowStage.of(self)
	if stage == null or not stage.is_playing():
		set_process(false)
		_show()
		return
	_reels[0].rotation.z -= delta * 2.6
	_reels[1].rotation.z -= delta * 2.1


func _show() -> void:
	var stage := CasinoShowStage.of(self)
	var on := stage != null and stage.is_playing()
	_label.text = "THE WHOLE SHOW" if chosen == 3 else String(CasinoShowCues.NUMBERS[chosen][0]).to_upper()
	_play.prompt = "Stop the tape" if on else "Run the whole show" if chosen == 3 else "Play “%s”" % CasinoShowCues.NUMBERS[chosen][0]
	_lamp.material_override = Blocks.material("#ff4a38 g3" if on else "#4a3820 r0.4")
