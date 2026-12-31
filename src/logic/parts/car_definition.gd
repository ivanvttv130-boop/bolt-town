class_name CarDefinition
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export var base_hp: float = 90.0
@export var mass_kg: float = 1050.0
@export var gear_ratios: PackedFloat32Array = PackedFloat32Array([3.2, 2.1, 1.4, 1.0])
@export var final_drive: float = 3.7
@export var tyre_radius_m: float = 0.31
@export var redline_rpm: float = 6000.0
@export var shift_light_rpm: float = 5500.0
@export var stock_parts: Dictionary = {}
