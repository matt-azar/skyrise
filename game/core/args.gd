class_name Args
## Reads `--name=value` and `--name` flags given after `--` on the command line.


static func has(id: String) -> bool:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--" + id or arg.begins_with("--%s=" % id):
			return true
	return false


static func value(id: String, fallback: String = "") -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--%s=" % id):
			return arg.get_slice("=", 1)
	return fallback
