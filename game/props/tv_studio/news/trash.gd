extends Prop
## An overflowing wastebasket. The headlines that did not make it are in there.

var _handle: Interactable
var _next := 0


func _ready() -> void:
	add_to_group(PaperPlane.BINS)
	_next = absi(hash(str(global_position.snapped(Vector3.ONE * 0.1)))) % 8
	_handle = handle("Uncrumple one", Vector3(0.36, 0.5, 0.36), Vector3(0, 0.25, 0), func(player: Player) -> void:
		var hands := Hands.of(player)
		if hands.item != null:
			sound("page", Vector3(0, 0.35, 0), -4.0, 0.7)
			hands.discard()
			return
		var lines: Array = NewsDesk.data().trash
		var headline := String(lines[_next % lines.size()])
		_next += 1
		sound("page", Vector3(0, 0.35, 0), -2.0, 0.8)
		hands.take(NewsSheet.held({"lines": ["", "", headline, "", "", "", "XXXXXX NO XXXXXX"], "columns": 34, "rows": 12, "size": [0.21, 0.15], "headline": headline.left(22)}, "Crumpled headline"))
		Captions.say(self, "\"%s\"" % headline.capitalize(), 4.0))


func _process(_delta: float) -> void:
	var held := Hands.carried(self)
	_handle.prompt = "Uncrumple one" if held == null else "Throw away " + held.title.to_lower()
