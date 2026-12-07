extends "res://scripts/ui/scratch_packaging_print.gd"

const PrintSet := preload("res://scripts/ui/scratch_packaging_print.gd")

## Physical print plates for the scratch counter, independent of opening rules.
@export var lid_wrap: Texture2D
@export var base_wrap: Texture2D
@export var seal: Texture2D
@export var lining: Texture2D
@export var insert: Texture2D
@export var counter: Texture2D
@export var foil_band: Texture2D
@export var editions: Dictionary[String,Texture2D]
@export var collections: Dictionary[String,Texture2D]
## Each entry points to the four plates needed for one printed issue.
@export var variants: Dictionary[String, String]
var _loaded: Dictionary[String, PrintSet]


func print_for(item: Dictionary) -> PrintSet:
	var series := str(item.get("series","roadside"))
	var edition := str(item.get("edition","Original"))
	if not collections.has(series): series = "roadside"
	if not editions.has(edition): edition = "Original"
	var key := series+"/"+edition
	if not variants.has(key): return self
	if not _loaded.has(key):
		_loaded[key] = load(variants[key]) as PrintSet
	return _loaded[key] if _loaded[key] else self
