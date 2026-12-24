extends Prop
## The pool log on its stand. Its last page changes once somebody has swum the sixty-fourth length.

var _pages: Document


func _ready() -> void:
	_open()
	GymPool.hear(self, func(what: StringName) -> void:
		if what == &"mile":
			_open())


func _open() -> void:
	if _pages != null:
		_pages.queue_free()
	_pages = Document.new()
	_pages.name = "Log"
	_pages.text = "gym_pool/log_64" if Facts.has(GymPoolIvy.FACT) else "gym_pool/log"
	_pages.position = Vector3(0, 1.062, 0.0)
	_pages.rotation_degrees.x = 22.0
	add_child(_pages)
