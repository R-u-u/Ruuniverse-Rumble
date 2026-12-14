extends Node

const Profile = preload("res://player/profile.gd")
var profile: Profile


func _ready():
	# Script-based suites manage their own isolated profiles.
	var args := OS.get_cmdline_args()
	if OS.has_feature("editor") and ("-s" in args or "--script" in args):
		return
	profile = Profile.new()
	if profile.files.locked:
		push_warning(profile.message)


func _exit_tree():
	if profile and not profile.files.locked and not profile.save():
		push_error(profile.message)
