class_name MergeBalance
extends Resource

@export var board_w: int = 7
@export var board_h: int = 8
@export var crate_cell: Vector2i = Vector2i(3, 7)
@export var start_items: int = 6
@export var energy_max: int = 30
@export var energy_regen_seconds: float = 90.0
@export var refill_price: int = 60
@export var order_slots: int = 3
@export var coin_base: int = 3
@export var xp_base: int = 1
@export var xp_per_level: int = 10
@export var two_item_from_level: int = 3
@export var two_item_chance: float = 0.4
@export var fresh_seconds: float = 180.0
@export var fresh_bonus: float = 0.5
@export var seed: int = 20261212
@export var chains: Array[MergeChain] = []
