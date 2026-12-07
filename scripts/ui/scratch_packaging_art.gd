extends Resource

## Physical print plates for the scratch counter, independent of opening rules.
@export var single_pack: Texture2D
@export var inner_pack: Texture2D
@export var sleeve: Texture2D
@export var lid: Texture2D
@export var lid_wrap: Texture2D
@export var base_wrap: Texture2D
@export var seal: Texture2D
@export var lining: Texture2D
@export var insert: Texture2D
@export var counter: Texture2D
@export var foil_band: Texture2D
@export var editions: Dictionary[String,Texture2D]
@export var collections: Dictionary[String,Texture2D]
