class_name CrewFund
## What the crew has earned. Kept on the host's computer between sessions.

const START := 6000


static func load_all() -> Dictionary:
	var file := ConfigFile.new()
	file.load(Settings.save_path())
	return {
		"money": maxi(int(file.get_value("crew", "money", START)), 0),
		"done": file.get_value("crew", "done", {}),
	}


static func store(money: int, done: Dictionary) -> void:
	var file := ConfigFile.new()
	file.set_value("crew", "money", money)
	file.set_value("crew", "done", done)
	var error := file.save(Settings.save_path())
	if error != OK:
		push_warning("Could not save the crew fund: %s" % error_string(error))
