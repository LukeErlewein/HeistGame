extends "res://levels/merge_meshes.gd"
## Where the crew hangs out between jobs. The job table, lockers and weapon
## wall open the crew screen on your own machine; the van starts the job.

## The job sign: meters of board to fill, and how big its letters may get.
const SIGN_WIDTH := 2.7
const SIGN_SIZE := 0.0033
const REST := preload("res://assets/surfaces/holo_green.tres")
const TARGET := preload("res://assets/surfaces/holo_amber.tres")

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
	$Decor/Bench/Interactable.used_here.connect(func(_o: StringName) -> void: crew_screen.open_at(crew_screen.Tab.UPGRADES))
	$Decor/Moth/Interactable.used_here.connect(func(_o: StringName) -> void:
		get_tree().get_first_node_in_group("radio").say($Decor/Moth/Person.next_line(heist)))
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
	$Decor/Money/Cash.show_money(heist.fund - Jobs.price(heist.prep))
	# The place on the board lights up in the little city.
	for id in ["PawnShop", "Bank", "Club"]:
		$Decor/City.get_node(id).material_override = TARGET if heist.contract().site == StringName(id) else REST
	job_sign.text = heist.contract().display_name
	_fit(job_sign, SIGN_WIDTH)
	job_text.text = "%d bags, pays x%s\n%s\n%d prepared" % [heist.bags_needed(), snappedf(heist.pay_rate(), 0.01), heist.tonight().name.to_lower(), heist.prep.size()]
	van_sign.text = "START THE JOB" if not Network.in_session or multiplayer.is_server() else "HOST DRIVES"
	for trophy in trophies.get_children():
		trophy.visible = _has_done(trophy.name.to_lower())


## Shrinks a sign until its words fit on the board.
func _fit(sign_text: Label3D, width: float) -> void:
	var words := sign_text.font.get_string_size(sign_text.text, HORIZONTAL_ALIGNMENT_LEFT, -1, sign_text.font_size).x
	sign_text.pixel_size = minf(SIGN_SIZE, width / (words + sign_text.outline_size))


## A job id, or "scoop_" + site for a story that made the front page.
func _has_done(id: String) -> bool:
	return heist.jobs_done.get(id, heist.jobs_done.get(StringName(id), 0)) > 0
