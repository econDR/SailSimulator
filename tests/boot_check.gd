extends SceneTree

## Fresh-import boot check: load the main scene script and main scene without parse errors.


func _init() -> void:
	var main_script := load("res://scripts/main.gd")
	if main_script == null:
		print("BOOT_FAIL could not load main.gd")
		quit(1)
		return
	var scene := load("res://scenes/main.tscn")
	if scene == null:
		print("BOOT_FAIL could not load main.tscn")
		quit(1)
		return
	var root = scene.instantiate()
	if root == null:
		print("BOOT_FAIL could not instantiate main scene")
		quit(1)
		return
	root.queue_free()
	print("BOOT_OK")
	quit(0)
