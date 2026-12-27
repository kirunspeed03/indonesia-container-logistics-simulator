extends SceneTree

const MAIN_SCENE := "res://scenes/Main.tscn"
const SCREENSHOT_PATH := "build/runtime-smoke.png"

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var packed := load(MAIN_SCENE) as PackedScene
	if packed == null:
		push_error("SMOKE TEST FAILED: Main.tscn could not be loaded.")
		quit(1)
		return

	var scene := packed.instantiate()
	if scene == null:
		push_error("SMOKE TEST FAILED: Main.tscn could not be instantiated.")
		quit(1)
		return

	root.add_child(scene)
	for i in range(45):
		await process_frame

	var camera := get_root().get_camera_3d()
	if camera == null or not camera.current:
		push_error("SMOKE TEST FAILED: no active Camera3D after scene startup.")
		quit(1)
		return

	if scene.get_child_count() < 4:
		push_error("SMOKE TEST FAILED: environment and vehicle nodes were not created.")
		quit(1)
		return

	var image := get_root().get_texture().get_image()
	if image == null or image.is_empty():
		push_error("SMOKE TEST FAILED: rendered viewport image is empty.")
		quit(1)
		return

	var err := image.save_png(SCREENSHOT_PATH)
	if err != OK:
		push_error("SMOKE TEST FAILED: could not save screenshot. Error: %s" % err)
		quit(1)
		return

	print("SMOKE TEST PASSED: active camera, scene objects, and rendered frame.")
	print("SCREENSHOT: " + SCREENSHOT_PATH)
	quit(0)
