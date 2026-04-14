extends PlayerBase

func _ready():
	perks = [
		{ "text": "SWIFT SWORD", "is_class_perk": true },
		{ "text": "AGILE DODGE", "is_class_perk": true },
		{ "text": "BALANCED STATS", "is_class_perk": true }
	]
	
	super._ready()
	print("Knight initialized!")
