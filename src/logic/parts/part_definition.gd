class_name PartDefinition
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export var kind: String = "fixed"
@export var hp_mult: float = 1.0
@export var grip: float = 1.0
@export var weight_kg: float = 0.0
@export var price: int = 0
@export var rare: bool = false
@export var sold_in_store: bool = false
@export var fastener_count: int = 0
@export var connection_ids: PackedStringArray = PackedStringArray()
@export var blocked_by_kinds: PackedStringArray = PackedStringArray()
