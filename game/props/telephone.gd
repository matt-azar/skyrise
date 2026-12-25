extends Prop
## A telephone that only stands there.

@export_enum("dial", "keys", "plain", "office") var style := "dial"
@export var color := "#d06a28"


func _ready() -> void:
	TelephoneParts.body(self, style, color)
	TelephoneParts.handset(self, color, TelephoneParts.OFFICE_REST if style == "office" else TelephoneParts.REST)
