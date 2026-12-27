class_name Job
extends Resource
## One contract: what the crew has to bring back, and what it pays.
## Listed in heist/jobs/jobs.gd.

@export var display_name := ""
## The node name of the site in main.tscn.
@export var site: StringName = &"PawnShop"
@export_multiline var description := ""
## What must be among the bags, by their `contents`. "" is the safe's bag.
@export var must_have: Array[String] = [""]
## Bags needed on top of one for each crew member.
@export var extra_bags := 2
@export var pay := 1.0
## Added to every police wave.
@export var extra_officers := 0
## Seconds taken off the time before police arrive.
@export var faster_police := 0.0
## The guards start out suspicious.
@export var on_edge := false
