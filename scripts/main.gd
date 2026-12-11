extends Node3D

## Preload script classes so a fresh clone works before Godot writes .godot class cache.
const BoatPhysicsScript := preload("res://scripts/boat_physics.gd")
const BoatVisualScript := preload("res://scripts/boat_visual.gd")
const HelmHudScript := preload("res://scripts/hud.gd")
const ScenariosScript := preload("res://scripts/scenarios.gd")
const WorldEnvScript := preload("res://scripts/world_env.gd")

## Camera sits on the windward bench, never astride the tiller.
const SEAT_X := 1.02
const SEAT_Y := 1.42
const SEAT_Z := 3.12

var phys = BoatPhysicsScript.new()
var boat
var hud
var camera: Camera3D
var hands: Node3D
var hand_aft: Node3D
var hand_fwd: Node3D
var knee: Node3D
var tiller_view: Node3D
var scenarios: Array[Dictionary] = []
var scenario_index := 0
var scenario_time := 0.0
## +1 = seated to starboard (windward when on starboard tack), -1 = port.
var seat_side := 1.0
var seat_x := SEAT_X
var crossing := false
var help_on := true
var dragging := false


func _ready() -> void:
	scenarios = ScenariosScript.all()
	var world = WorldEnvScript.new()
	world.build()
	add_child(world)

	boat = BoatVisualScript.new()
	boat.build()
	add_child(boat)

	camera = Camera3D.new()
	camera.fov = 68.0
	camera.near = 0.05
	camera.current = true
	boat.heel_root.add_child(camera)

	hands = Node3D.new()
	hands.name = "HelmHands"
	camera.add_child(hands)
	# Windward knee/thigh in the near foreground: sells sitting on the bench, not astride.
	knee = _make_knee(Color(0.22, 0.28, 0.38))
	hands.add_child(knee)
	# Two-handed grip along the tiller: aft hand nearer the free end, forward hand toward the rudder head.
	hand_aft = _make_hand(Color(0.92, 0.72, 0.55))
	hand_fwd = _make_hand(Color(0.88, 0.68, 0.50))
	hands.add_child(hand_aft)
	hands.add_child(hand_fwd)

	tiller_view = Node3D.new()
	tiller_view.name = "TillerView"
	hands.add_child(tiller_view)
	var shaft := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.015
	tm.bottom_radius = 0.02
	tm.height = 1.05
	shaft.mesh = tm
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.42, 0.26, 0.13)
	shaft.material_override = wood
	# Shaft runs forward into the scene, slightly down, across the lap from windward.
	shaft.rotation_degrees = Vector3(82.0, 0.0, 0.0)
	shaft.position = Vector3(0.0, -0.02, -0.12)
	tiller_view.add_child(shaft)
	var grip := MeshInstance3D.new()
	var gm := SphereMesh.new()
	gm.radius = 0.026
	gm.height = 0.05
	grip.mesh = gm
	grip.material_override = wood
	grip.position = Vector3(0.0, 0.04, 0.28)
	tiller_view.add_child(grip)

	hud = HelmHudScript.new()
	hud.build()
	add_child(hud)

	var start_scenario := 0
	var env_scenario := OS.get_environment("SAILSIM_CAPTURE_SCENARIO")
	if env_scenario != "":
		start_scenario = int(env_scenario)
	_load_scenario(start_scenario)

	if OS.get_environment("SAILSIM_CAPTURE") == "1":
		_capture_later()


func _make_hand(color: Color) -> Node3D:
	var root := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color

	# Forearm comes from the windward/outboard side of the view toward the shaft.
	var forearm := MeshInstance3D.new()
	var fm := CapsuleMesh.new()
	fm.radius = 0.028
	fm.height = 0.26
	forearm.mesh = fm
	forearm.material_override = mat
	forearm.name = "Forearm"
	root.add_child(forearm)

	var palm := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.07, 0.035, 0.09)
	palm.mesh = pm
	palm.material_override = mat
	palm.position = Vector3(0.0, 0.0, 0.0)
	palm.name = "Palm"
	root.add_child(palm)

	for i in 4:
		var finger := MeshInstance3D.new()
		var fmesh := CapsuleMesh.new()
		fmesh.radius = 0.008
		fmesh.height = 0.055
		finger.mesh = fmesh
		finger.material_override = mat
		finger.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		finger.position = Vector3((i - 1.5) * 0.015, -0.005, -0.055)
		root.add_child(finger)
	return root


func _make_knee(color: Color) -> Node3D:
	var root := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	var thigh := MeshInstance3D.new()
	var tm := CapsuleMesh.new()
	tm.radius = 0.07
	tm.height = 0.34
	thigh.mesh = tm
	thigh.material_override = mat
	thigh.rotation_degrees = Vector3(95.0, 0.0, 0.0)
	root.add_child(thigh)
	return root


func _load_scenario(i: int) -> void:
	scenario_index = clampi(i, 0, scenarios.size() - 1)
	phys.apply_scenario(scenarios[scenario_index])
	scenario_time = 0.0
	crossing = false
	seat_side = 1.0 if phys.windward_is_starboard() else -1.0
	seat_x = SEAT_X * seat_side
	_pose_helm(0.0, true)


func _physics_process(dt: float) -> void:
	# 1) Input moves the tiller immediately.
	_read_helm(dt)
	# 2) Hands and tiller mesh follow the tiller angle at once (before the bow turns).
	_pose_tiller_visual()
	scenario_time += dt
	var sc: Dictionary = scenarios[scenario_index]
	if float(sc.current_change_s) > 0.0 and scenario_time > float(sc.current_change_s):
		phys.current = phys.current.lerp(sc.current_later, clampf(dt * 0.15, 0.0, 1.0))
	# 3) Physics integrates rudder force → yaw → heading. No direct heading from keys.
	phys.step(dt)

	_update_seat(dt)
	boat.update_from(phys, dt)
	_pose_camera_seat()
	_pose_tiller_visual()

	hud.refresh(phys, str(sc.name), scenarios, scenario_index)


func _update_seat(dt: float) -> void:
	# Target seat is always the windward bench. Never rest astride the tiller.
	var want_side := 1.0 if phys.windward_is_starboard() else -1.0
	# Near head-to-wind keep the previous windward side until the new tack is clear.
	if absf(phys.awa) < deg_to_rad(14.0) and not crossing:
		want_side = seat_side
	elif absf(want_side - seat_side) > 0.5:
		crossing = true

	if crossing:
		# Brief crossover only while the tack completes; settle fully on the new side.
		var mid := 0.0
		if absf(phys.awa) < deg_to_rad(18.0):
			seat_x = lerpf(seat_x, mid, clampf(dt * 3.2, 0.0, 1.0))
		else:
			seat_side = want_side
			seat_x = lerpf(seat_x, SEAT_X * seat_side, clampf(dt * 3.8, 0.0, 1.0))
			if absf(seat_x - SEAT_X * seat_side) < 0.04:
				seat_x = SEAT_X * seat_side
				crossing = false
	else:
		seat_side = want_side
		seat_x = lerpf(seat_x, SEAT_X * seat_side, clampf(dt * 2.4, 0.0, 1.0))
		# Never leave the camera parked over the tiller as a resting pose.
		if absf(seat_x) < SEAT_X * 0.72:
			seat_x = SEAT_X * seat_side * 0.85


func _pose_camera_seat() -> void:
	# Seat on the windward bench, looking inboard and down at the tiller across the lap.
	var look_inboard := -seat_side * 24.0
	camera.position = Vector3(seat_x, SEAT_Y, SEAT_Z)
	camera.rotation_degrees = Vector3(
		-18.0,
		look_inboard,
		rad_to_deg(-phys.heel) * 0.08 - seat_side * 1.5
	)
	knee.position = Vector3(seat_side * 0.30, -0.12, 0.18)
	knee.rotation_degrees = Vector3(8.0, -seat_side * 20.0, seat_side * 12.0)
	knee.scale = Vector3(1.2, 1.0, 1.0)


func _pose_tiller_visual() -> void:
	# Hands and tiller mesh track phys.tiller 1:1. Bow heading is updated only in phys.step.
	var tiller_deg := rad_to_deg(phys.tiller)
	hands.position = Vector3(0.0, -0.28, -0.62)
	# Whole grip assembly yaws with the tiller so the control feel is immediate.
	hands.rotation_degrees = Vector3(0.0, tiller_deg, 0.0)

	tiller_view.position = Vector3(0.0, 0.0, 0.0)
	tiller_view.rotation_degrees = Vector3(12.0, -seat_side * 4.0, seat_side * 2.0)

	hand_aft.position = Vector3(seat_side * 0.02, 0.04, 0.20)
	hand_aft.rotation_degrees = Vector3(5.0, 0.0, -seat_side * 90.0)
	var aft_arm: MeshInstance3D = hand_aft.get_node("Forearm")
	aft_arm.position = Vector3(seat_side * 0.16, 0.05, 0.04)
	aft_arm.rotation_degrees = Vector3(15.0, -seat_side * 15.0, -seat_side * 75.0)
	var aft_palm: MeshInstance3D = hand_aft.get_node("Palm")
	aft_palm.scale = Vector3(1.35, 1.2, 1.25)

	hand_fwd.position = Vector3(seat_side * 0.01, 0.02, -0.05)
	hand_fwd.rotation_degrees = Vector3(3.0, 0.0, -seat_side * 88.0)
	var fwd_arm: MeshInstance3D = hand_fwd.get_node("Forearm")
	fwd_arm.position = Vector3(seat_side * 0.17, 0.04, 0.03)
	fwd_arm.rotation_degrees = Vector3(12.0, -seat_side * 12.0, -seat_side * 72.0)
	var fwd_palm: MeshInstance3D = hand_fwd.get_node("Palm")
	fwd_palm.scale = Vector3(1.3, 1.15, 1.2)


func _pose_helm(_dt: float, snap: bool) -> void:
	if snap:
		seat_x = SEAT_X * seat_side
	_pose_camera_seat()
	_pose_tiller_visual()


func _read_helm(dt: float) -> void:
	# Keys and mouse only change tiller angle. They never write heading or yaw_rate.
	var rate := deg_to_rad(38.0) * dt
	var holding := dragging
	if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		phys.set_tiller_input(-rate)
		holding = true
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		phys.set_tiller_input(rate)
		holding = true
	if Input.is_key_pressed(KEY_SPACE):
		holding = true
	if Input.get_connected_joypads().size() > 0:
		var ax := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
		if absf(ax) > 0.12:
			phys.set_tiller_input(ax * rate * 1.4)
			holding = true
	phys.helm_held = holding
	if Input.is_key_pressed(KEY_F):
		phys.set_throttle(0.7)
	if Input.is_key_pressed(KEY_B):
		phys.set_throttle(-0.85)
	if Input.is_key_pressed(KEY_N):
		phys.engine = true
		phys.throttle = 0.0
	if Input.is_key_pressed(KEY_Q):
		phys.nudge_main(0.35 * dt)
	if Input.is_key_pressed(KEY_E):
		phys.nudge_main(-0.35 * dt)
	if Input.is_key_pressed(KEY_Z):
		phys.nudge_jib(0.35 * dt)
	if Input.is_key_pressed(KEY_C):
		phys.nudge_jib(-0.35 * dt)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k := event as InputEventKey
		if k.keycode >= KEY_1 and k.keycode <= KEY_9:
			_load_scenario(k.keycode - KEY_1)
		elif k.keycode == KEY_0:
			_load_scenario(9)
		elif k.keycode == KEY_R:
			_load_scenario(scenario_index)
		elif k.keycode == KEY_H:
			help_on = not help_on
			hud.set_help_visible(help_on)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			dragging = mb.pressed
	elif event is InputEventMouseMotion and dragging:
		var mm := event as InputEventMouseMotion
		phys.set_tiller_input(mm.relative.x * 0.004)


func _capture_later() -> void:
	var delay := 2.4
	var env_delay := OS.get_environment("SAILSIM_CAPTURE_DELAY")
	if env_delay != "":
		delay = float(env_delay)
	await get_tree().create_timer(delay).timeout
	# Hold tiller hard to port; capture after a few physics frames so heading has only begun to lag.
	if OS.get_environment("SAILSIM_CAPTURE_TILLER") == "1":
		var h0: float = phys.heading
		phys.tiller = -deg_to_rad(30.0)
		phys.tiller_rate = 0.0
		phys.helm_held = true
		_pose_tiller_visual()
		boat.update_from(phys, 0.0)
		await RenderingServer.frame_post_draw
		for i in 6:
			phys.helm_held = true
			phys.tiller = -deg_to_rad(30.0)
			phys.step(1.0 / 60.0)
			boat.update_from(phys, 1.0 / 60.0)
			_pose_camera_seat()
			_pose_tiller_visual()
			hud.refresh(phys, str(scenarios[scenario_index].name), scenarios, scenario_index)
			await get_tree().process_frame
		print("CAPTURE_TILLER tiller_deg=", rad_to_deg(phys.tiller), " heading_delta_deg=", rad_to_deg(wrapf(phys.heading - h0, -PI, PI)))
	if OS.get_environment("SAILSIM_CAPTURE_TACK") == "1":
		for i in 220:
			phys.set_tiller_input(-deg_to_rad(0.55))
			phys.helm_held = true
			phys.step(1.0 / 60.0)
			_update_seat(1.0 / 60.0)
			boat.update_from(phys, 1.0 / 60.0)
			_pose_helm(1.0 / 60.0, false)
			await get_tree().process_frame
		# Let the seat finish on the new windward bench.
		for i in 90:
			phys.helm_held = false
			phys.step(1.0 / 60.0)
			_update_seat(1.0 / 60.0)
			boat.update_from(phys, 1.0 / 60.0)
			_pose_helm(1.0 / 60.0, false)
			await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := OS.get_environment("SAILSIM_CAPTURE_PATH")
	if path == "":
		path = "/tmp/sailsim-capture.png"
	img.save_png(path)
	get_tree().quit()
