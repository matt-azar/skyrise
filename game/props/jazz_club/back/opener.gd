class_name LullBackOpener
extends Interactable
## Something that opens and shuts: a door, a lid, a drawer or a blind.

signal moved(open: bool)

var words: Array[String] = ["Open", "Close"]
var noises: Array[String] = [] # Opening, then shutting.
var seconds := 0.5
var pose := Callable()
var home: Prop
var is_open := false

var _at := 0.0
var _tween: Tween


func _init() -> void:
	super()
	used.connect(func(_player: Player) -> void: turn(not is_open))


func turn(now: bool, instant := false) -> void:
	is_open = now
	prompt = words[1 if now else 0]
	if _tween != null:
		_tween.kill()
	if instant or not is_inside_tree():
		_to(1.0 if now else 0.0)
	else:
		if not noises.is_empty():
			home.sound(noises[0 if now else noises.size() - 1], home.to_local(global_position), -9.0, randf_range(0.94, 1.06))
		_tween = create_tween().set_trans(Tween.TRANS_SINE)
		_tween.tween_method(_to, _at, 1.0 if now else 0.0, seconds)
	moved.emit(now)


func _to(at: float) -> void:
	_at = at
	pose.call(at)
