extends Prop
## A cushion and a saucer. Nobody has ever been seen on the cushion, but it is warm, and a
## saucer filled while nobody looks is soon empty.

const DISH := Vector3(0.42, 0.019, 0.06)
const PATIENCE := 20.0

var full := true

var _milk: MeshInstance3D
var _use: Interactable


func _ready() -> void:
	remember()
	_milk = lathe([Vector2(0.060, 0), Vector2(0, 0.0005)], DISH, "#efeade r0.25")
	handle("Feel the cushion", Vector3(0.5, 0.2, 0.5), Vector3(0, 0.1, 0), func(_player: Player) -> void:
		sound("cathedral_nave_purr", Vector3(-0.1, 0.1, -0.2), -14.0)
		Captions.say(self, "Still warm.", 2.5))
	_use = handle("", Vector3(0.24, 0.14, 0.24), DISH + Vector3(0, 0.04, 0), func(_player: Player) -> void:
		if full:
			Captions.say(self, "Full to the brim. Nobody has touched it yet.", 2.5)
			_wait()
			return
		full = true
		sound("cathedral_nave_drop", DISH, -8.0, 0.8)
		_show()
		_wait())
	_show()


## Whoever drinks it doesn't care to be watched.
func _wait() -> void:
	var here := Cathedral.of(self)
	if here == null:
		return
	await get_tree().create_timer(PATIENCE, false).timeout
	if is_inside_tree():
		here.when_unseen(self, DISH, func() -> void:
			full = false
			_show())


func _show() -> void:
	_milk.visible = full
	_use.prompt = "Look in the saucer" if full else "Fill the saucer"


func capture() -> Variant:
	return full


func restore(state: Variant) -> void:
	full = bool(state)
	_show()
