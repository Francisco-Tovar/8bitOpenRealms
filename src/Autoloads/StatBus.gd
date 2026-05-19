extends Node

var selected_character: String = "Knight"

signal hp_changed(current: float, max_val: float)
signal mp_changed(current: float, max_val: float)
signal stats_updated(att: int, def: int, spd: int, dex: int, vit: int, wis: int)
signal map_updated(active_chunks: Dictionary)
signal artifact_equipped(is_active: bool)
signal session_win
signal session_fail
signal gold_changed(amount: int)
signal spawn_text(pos: Vector2, text: String, color: Color, is_crit: bool)
signal spawn_blood(pos: Vector2, damage: int)
signal perks_updated(perks: Array)
signal exp_changed(current: float, required: float)
signal leveled_up(new_level: int)

signal show_tooltip(item: ItemData, global_pos: Vector2)
signal hide_tooltip()
