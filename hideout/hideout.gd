extends "res://levels/merge_meshes.gd"
## Where the crew hangs out between jobs. The job table, lockers and weapon
## wall open the crew screen on your own machine; the van starts the job.

@export var heist: Node
@export var crew_screen: Control

@onready var fund_sign: Label3D = %FundSign
@onready var job_sign: Label3D = %JobSign
@onready var job_text: Label3D = %JobText
@onready var van_sign: Label3D = %VanSign
@onready var trophies: Node3D = %Trophies


func _ready() -> void:
	super()
	$JobTable/Interactable.used_here.connect(func(_o: StringName) -> void: crew_screen.open_at(crew_screen.Tab.JOB))
	$Lockers/Interactable.used_here.connect(func(_o: StringName) -> void: crew_screen.open_at(crew_screen.Tab.ROLE))
	$WeaponWall/Interactable.used_here.connect(func(_o: StringName) -> void: crew_screen.open_at(crew_screen.Tab.ARSENAL))
	var van: Interactable = $VanDoor/Interactable
	van.condition = func(_player: Node3D, _option: StringName) -> bool: return multiplayer.is_server()
	van.used_here.connect(func(_o: StringName) -> void: heist.start())


func _process(_delta: float) -> void:
	visible = not heist.started or not Network.in_session
	# Only draw the place that is being robbed. The menu shows one too.
	for site: Site in heist.sites:
		site.visible = site == heist.site and not heist.in_hideout()
	if not visible:
		return
	fund_sign.text = "CREW FUND\n" + Jobs.money(heist.fund - Jobs.price(heist.prep))
	job_sign.text = heist.contract().display_name
	job_text.text = "%d bags\npays x%s\n%d prepared" % [heist.bags_needed(), heist.contract().pay, heist.prep.size()]
	van_sign.text = "START THE JOB" if not Network.in_session or multiplayer.is_server() else "HOST DRIVES"
	for trophy in trophies.get_children():
		trophy.visible = _has_done(trophy.name.to_lower())


## A job id, or "scoop_" + site for a story that made the front page.
func _has_done(id: String) -> bool:
	return heist.jobs_done.get(id, heist.jobs_done.get(StringName(id), 0)) > 0
