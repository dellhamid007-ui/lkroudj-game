extends Node

# Autoload "Game": remembers who each player picked, across all rooms.

const CHARACTERS := ["abdelhamid", "adnane", "anes", "maram"]

var picks := {"p1": "abdelhamid", "p2": "adnane"}

func texture(character: String, pose: String) -> Texture2D:
	return load("res://Sprites/%s-%s.png" % [character, pose])
