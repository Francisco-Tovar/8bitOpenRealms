extends Control

func _ready():
	print("CharacterHub: Ready. Awaiting deployment.")
	# Focus the deploy button if it exists
	if has_node("DeployButton"):
		$DeployButton.grab_focus()

func deploy_to_realm(character_class: String):
	print("CharacterHub: Deploying as ", character_class)
	# Logic to set player class in a Global or Pass to Main
	# For now, just change to Main scene
	get_tree().change_scene_to_file("res://src/Main.tscn")

func _on_deploy_button_pressed():
	deploy_to_realm("Knight")
