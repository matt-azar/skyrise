extends Prop
## Mt. Harrow. A spoon of soda, then the vinegar. After the first time, it knows.

const RIM := Vector3(0, 0.33, 0)

var soda := false
var times := 0

var _handle: Interactable
var _powder: MeshInstance3D
var _foam: Node3D
var _busy := false


func _ready() -> void:
	remember()
	_powder = cylinder(0.028, 0.004, RIM + Vector3(0, -0.02, 0), "#f4f2ec r1")
	_foam = pivot(Vector3.ZERO)
	var stuff := "#d8563a r0.4 g0.15"
	for i: int in 26:
		var a := i * 2.4
		var down := float(i) / 25.0
		var out := lerpf(0.02, 0.235, down)
		ball(lerpf(0.026, 0.034, down), Vector3(cos(a) * out, lerpf(0.34, 0.03, down), sin(a) * out), stuff, _foam)
	_handle = handle("", Vector3(0.46, 0.36, 0.46), Vector3(0, 0.18, 0), func(_player: Player) -> void: use())
	_foam.visible = false
	_show()


func capture() -> Variant:
	return [soda, times]


func restore(state: Variant) -> void:
	soda = state[0]
	times = int(state[1])
	_show()


func use() -> void:
	if _busy:
		return
	if not soda:
		if times > 0 and times % 2 == 1: # It has had enough of waiting.
			go_off()
			return
		soda = true
		sound("school_pour", RIM, -14.0, 1.8)
	else:
		sound("school_pour", RIM, -8.0)
		go_off()
	_show()


func go_off() -> void:
	_busy = true
	times += 1
	soda = false
	_show()
	await get_tree().create_timer(0.7 if times % 2 == 1 else 0.05, false).timeout
	sound("school_volcano", RIM, -5.0)
	fact("school_volcano")
	if times % 2 == 0:
		Captions.say(self, "You hadn't poured it yet.")
	_foam.visible = true
	_foam.scale = Vector3(0.12, 0.6, 0.12)
	_foam.position.y = 0.12
	var flow := create_tween().set_parallel()
	flow.tween_property(_foam, "scale", Vector3.ONE, 1.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	flow.tween_property(_foam, "position:y", 0.0, 1.6)
	flow.chain().tween_interval(3.0)
	flow.chain().tween_property(_foam, "scale", Vector3(0.9, 0.02, 0.9), 2.5)
	flow.chain().tween_callback(func() -> void:
		_foam.visible = false
		_busy = false)


func _show() -> void:
	_handle.prompt = "Pour the vinegar" if soda else "Put in the soda"
	_powder.visible = soda
