class_name SchemaCheck
## Checks data against the parts of JSON Schema that data/schema uses.

static var _patterns: Dictionary[String, RegEx] = {}


## Returns one line per problem. Empty means valid.
static func check(value: Variant, schema: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	_check(value, schema, schema, "", problems)
	return problems


static func _check(
		value: Variant, schema: Dictionary, root: Dictionary, at: String, problems: PackedStringArray
) -> void:
	if schema.has("$ref"):
		_check(value, root["$defs"][String(schema["$ref"]).get_file()], root, at, problems)
		return
	var type := String(schema.get("type", ""))
	if not type.is_empty() and not _is_type(value, type):
		problems.append("%s: expected %s" % [at, type])
		return
	if schema.has("enum") and value not in schema.enum:
		problems.append("%s: expected one of %s" % [at, schema.enum])
	if (value is float or value is int) and value < schema.get("minimum", -INF):
		problems.append("%s: below %s" % [at, schema.minimum])
	if (value is float or value is int) and value > schema.get("maximum", INF):
		problems.append("%s: above %s" % [at, schema.maximum])
	if value is String and schema.has("pattern"):
		if not _patterns.has(schema.pattern):
			_patterns[schema.pattern] = RegEx.create_from_string(schema.pattern)
		if _patterns[schema.pattern].search(value) == null:
			problems.append("%s: '%s' does not match %s" % [at, value, schema.pattern])
	if value is Array:
		if value.size() < schema.get("minItems", 0) or value.size() > schema.get("maxItems", INF):
			problems.append("%s: wrong number of items" % at)
		for i: int in value.size():
			_check(value[i], schema.get("items", {}), root, "%s[%d]" % [at, i], problems)
	if value is Dictionary:
		var known: Dictionary = schema.get("properties", {})
		for key: String in schema.get("required", []):
			if not value.has(key):
				problems.append("%s: missing %s" % [at, key])
		for key: String in value:
			var other: Variant = schema.get("additionalProperties", true)
			if known.has(key):
				_check(value[key], known[key], root, "%s.%s" % [at, key], problems)
			elif other is Dictionary:
				_check(value[key], other, root, "%s.%s" % [at, key], problems)
			elif not other:
				problems.append("%s: unknown key %s" % [at, key])


static func _is_type(value: Variant, type: String) -> bool:
	match type:
		"object":
			return value is Dictionary
		"array":
			return value is Array
		"string":
			return value is String
		"boolean":
			return value is bool
		"number":
			return value is float or value is int
		"integer":
			return (value is float or value is int) and value == floorf(value)
	return false
