extends Node

# Factory Singleton for clean enemy/boss instantiation
# Usage: Instantiate.Minotaur(10)

var minotaur_scene = preload("res://src/Bosses/Minotaur.tscn")
var crab_scene = preload("res://src/Enemies/Crab.tscn")
var rolly_scene = preload("res://src/Enemies/RollyPolly.tscn")
var bat_scene = preload("res://src/Enemies/Bat.tscn")
var elite_scorpion_scene = preload("res://src/Enemies/EliteScorpion.tscn")
var elite_crab_scene = preload("res://src/Enemies/EliteCrab.tscn")

func Minotaur(lvl: int = 10) -> Node:
	var b = minotaur_scene.instantiate()
	b.level = lvl
	return b

func Crab(lvl: int = 1) -> Node:
	var e = crab_scene.instantiate()
	e.level = lvl
	return e

func Rolly(lvl: int = 1) -> Node:
	var e = rolly_scene.instantiate()
	e.level = lvl
	return e

func Flyer(lvl: int = 1) -> Node:
	var e = bat_scene.instantiate()
	e.level = lvl
	return e

func EliteScorpion(lvl: int = 5) -> Node:
	var e = elite_scorpion_scene.instantiate()
	e.level = lvl
	return e

func EliteCrab(lvl: int = 5) -> Node:
	var e = elite_crab_scene.instantiate()
	e.level = lvl
	return e
