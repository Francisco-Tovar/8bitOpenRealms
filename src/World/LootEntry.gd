extends Resource
class_name LootEntry

@export var item: ItemData = null
@export var is_gold: bool = false
@export var drop_chance: float = 0.1 # 0.0 to 1.0
@export var min_amount: int = 1
@export var max_amount: int = 1
@export var enemy_name_filter: String = ""
