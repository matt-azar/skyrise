extends Prop
## A small thing somebody kept on their desk: a trophy or a photograph.

## "trophy" or "photograph".
@export var thing := "trophy"
## What is pictured: a piece of the pins sheet.
@export var pin := "beach"
@export var engraving := ""
@export var remark := ""

var _lifted: Node3D
var _tween: Tween


func _ready() -> void:
	_lifted = pivot(Vector3.ZERO)
	var made := ArtMesh.new()
	var tall := 0.17
	if thing == "trophy":
		made.block(Vector3(0, 0.02, 0), Vector3(0.07, 0.04, 0.07), "#2a1a10 r0.35", Basis.IDENTITY, true)
		made.block(Vector3(0, 0.02, 0.0355), Vector3(0.056, 0.022, 0.001), ArtMesh.PLATE)
		var cup: Array[Vector2] = [Vector2(0, 0.04), Vector2(0.022, 0.04), Vector2(0.02, 0.048), Vector2(0.006, 0.058), Vector2(0.006, 0.078),
				Vector2(0.016, 0.088), Vector2(0.032, 0.112), Vector2(0.038, 0.155), Vector2(0.035, 0.155), Vector2(0.029, 0.114), Vector2(0, 0.094)]
		lathe(cup, Vector3.ZERO, "#c99d50 r0.26 m0.75", _lifted)
		var gold := Blocks.material("#c99d50 r0.26 m0.75")
		for side: float in [-1.0, 1.0]: # A handle on each side.
			var bend := PackedVector3Array([Vector3(side * 0.033, 0.145, 0), Vector3(side * 0.052, 0.146, 0), Vector3(side * 0.057, 0.128, 0),
					Vector3(side * 0.045, 0.107, 0), Vector3(side * 0.024, 0.097, 0)])
			part(Shapes.tube(Shapes.bent(bend), 0.0032, gold, 8), Vector3.ZERO, _lifted)
		var knop: Array[Vector2] = [Vector2(0, 0.062), Vector2(0.008, 0.063), Vector2(0.011, 0.068), Vector2(0.008, 0.073), Vector2(0, 0.074)]
		lathe(knop, Vector3.ZERO, "#c99d50 r0.26 m0.75", _lifted)
		if not engraving.is_empty():
			words(engraving, 0.0075, Vector3(0, 0.02, 0.0365), Color("#1d140a"), "bold", _lifted).visibility_range_end = 2.5
	else:
		var cut: Array = ArtMesh.data().pins[pin]
		var size := Vector2(0.15, 0.15 * float(cut[3]) / float(cut[2]))
		var lean := Basis(Vector3.RIGHT, -0.2)
		tall = size.y + 0.03
		made.block(lean * Vector3(0, tall / 2.0, -0.006), Vector3(size.x + 0.024, size.y + 0.024, 0.012), "#3d2415 r0.45", lean, true)
		made.print_at(lean * Vector3(0, tall / 2.0, 0.001), size, Rect2(cut[0] / 1024.0, cut[1] / 1024.0, cut[2] / 1024.0, cut[3] / 1024.0), lean)
		made.block(Vector3(0, 0.05, -0.045), Vector3(0.03, 0.1, 0.004), "#3d2415 r0.45", Basis(Vector3.RIGHT, 0.45), true)
	part(made.finish(ArtMesh.material("pins", 0.7)), Vector3.ZERO, _lifted)
	handle("Pick up the " + thing, Vector3(0.12 if thing == "trophy" else 0.18, tall, 0.1), Vector3(0, tall / 2.0, 0), func(_player: Player) -> void: pick_up())


## Lifts it for a better look, then sets it down where it was.
func pick_up() -> void:
	if _tween != null and _tween.is_running():
		return
	sound("bowling_bar_set", Vector3.ZERO, -16.0, 1.3)
	Captions.say(self, remark)
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_lifted, ^"position", Vector3(0, 0.16, 0.16), 0.4)
	_tween.parallel().tween_property(_lifted, ^"rotation:x", -0.35, 0.4)
	_tween.tween_interval(2.6)
	_tween.tween_property(_lifted, ^"position", Vector3.ZERO, 0.4)
	_tween.parallel().tween_property(_lifted, ^"rotation:x", 0.0, 0.4)
	_tween.tween_callback(func() -> void: sound("bowling_bar_set", Vector3.ZERO, -12.0))
