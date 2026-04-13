extends Node

signal hp_changed(current: float, max_val: float)
signal stamina_changed(current: float, max_val: float)
signal ammo_changed(current: float, max_val: float)
signal map_updated(active_chunks: Dictionary)
signal artifact_equipped(is_active: bool)
signal session_win
signal session_fail
signal gold_changed(amount: int)
