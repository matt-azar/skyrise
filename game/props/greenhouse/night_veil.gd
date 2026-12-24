extends Node
## Darkens the whole picture while the greenhouse has its night, because baked
## light cannot be turned down. The game's own settings are never touched: it
## works on a copy and puts the old ones back afterward.

const DARK := 0.46
const SECONDS := 2.5

var _sky: WorldEnvironment
var _day: Environment
var _night: Environment
var _tween: Tween


func _ready() -> void:
	var garden := Garden.of(self)
	garden.changed.connect(func(key: StringName) -> void:
		if key == &"night":
			_turn(bool(garden.value(key, false))))
	if garden.value(&"night", false):
		_turn(true)


func _turn(night: bool) -> void:
	if _night == null:
		if not night or not _find():
			return
		_day = _sky.environment
		_night = _day.duplicate() as Environment
		_sky.environment = _night
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_parallel()
	_tween.tween_property(_night, ^"tonemap_exposure", _day.tonemap_exposure * (DARK if night else 1.0), SECONDS)
	_tween.tween_property(_night, ^"ambient_light_energy", _day.ambient_light_energy * (0.6 if night else 1.0), SECONDS)
	if not night:
		_tween.chain().tween_callback(_put_back)


func _find() -> bool:
	for node: Node in get_tree().root.find_children("*", "WorldEnvironment", true, false):
		_sky = node as WorldEnvironment
		if _sky.environment != null:
			return true
	return false


func _put_back() -> void:
	if _night != null and is_instance_valid(_sky) and _sky.environment == _night:
		_sky.environment = _day
	_night = null


func _exit_tree() -> void:
	_put_back()
