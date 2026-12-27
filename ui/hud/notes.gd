extends Control
## The crew's leads in the corner, and the page someone is reading.

const STAY := 3.0

@export var heist: Node

var _read_at := Vector3.ZERO

@onready var leads: Label = $Leads
@onready var page: PanelContainer = $Page
@onready var title: Label = $Page/Column/Title
@onready var text: Label = $Page/Column/Text


func _ready() -> void:
	heist.page_opened.connect(_open)


func _process(_delta: float) -> void:
	leads.visible = not heist.in_hideout() and not page.visible
	leads.text = "\n".join(_lines())
	var player := get_tree().get_first_node_in_group("local_player")
	if page.visible and (heist.in_hideout() or player == null or player.global_position.distance_to(_read_at) > STAY):
		page.hide()


func _open(clue: StringName) -> void:
	var player := get_tree().get_first_node_in_group("local_player")
	if player == null:
		return
	_read_at = player.global_position
	title.text = Stories.CLUES[clue].title
	text.text = Stories.CLUES[clue].text
	page.show()
	Sound.play(&"paper")
	# The labels only know how tall they are once they have wrapped.
	for i in 2:
		await get_tree().process_frame
		page.reset_size()


func _lines() -> PackedStringArray:
	var lines := PackedStringArray()
	for id: StringName in Stories.ALL:
		var story: Dictionary = Stories.ALL[id]
		if story.site != heist.site.name:
			continue
		var missing: Array = story.clues.filter(func(c: StringName) -> bool: return c not in heist.clues)
		if missing.size() == story.clues.size():
			continue
		var next: String = story.done if heist.has_used(id) else story.now if missing.is_empty() else Stories.CLUES[missing[0]].where
		lines.append("%s  %d/%d\n%s." % [story.title.to_upper(), story.clues.size() - missing.size(), story.clues.size(), next])
	return lines
