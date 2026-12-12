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
## Assembly origin = tiller head / rudder stock at the stern. Off screen in FP.
var tiller_assembly: Node3D
var hand_end: Node3D
var hand_mid: Node3D
var knee: Node3D
var tiller_shaft: MeshInstance3D
var tiller_grip: MeshInstance3D
var scenarios: Array[Dictionary] = []
var scenario_index := 0
var scenario_time := 0.0
## +1 = seated to starboard (windward when on starboard tack), -1 = port.
var seat_side := 1.0
var seat_x := SEAT_X
var crossing := false
var help_on := true
var dragging := false

## Camera-local pivot: just under the bottom of the FOV (stock off screen).
## Short visible stick: free end in the lower third, swing stays on screen at ±28°.
const PIVOT_CAM := Vector3(0.0, -0.58, 0.08)
## Free end of the stick in pivot-local space: ahead (−Z) and up into the lap.
const FREE_END_LOCAL := Vector3(0.0, 0.30, -0.52)
const SHAFT_LEN := 0.60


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

	# Knee is a camera sibling — does not yaw with the tiller.
	knee = _make_knee(Color(0.22, 0.28, 0.38))
	camera.add_child(knee)

	# Tiller assembly origin = stern pivot (stock). Hands are children so both swing together.
	tiller_assembly = Node3D.new()
	tiller_assembly.name = "TillerAssembly"
	camera.add_child(tiller_assembly)

	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.55, 0.30, 0.12)
	wood.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# Viewmodel: draw over cockpit mesh so the stick stays readable in FP.
	wood.no_depth_test = true
	# Draw shaft above hands so the stick reads through the grip.
	wood.render_priority = 12

	tiller_shaft = MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.022
	tm.bottom_radius = 0.030
	tm.height = SHAFT_LEN
	tiller_shaft.mesh = tm
	tiller_shaft.material_override = wood
	# Cylinder default axis is +Y. Pitch around X so +Y aims at the free end (−Z, +Y).
	tiller_shaft.position = FREE_END_LOCAL * 0.5
	var pitch_deg := rad_to_deg(atan2(-FREE_END_LOCAL.z, FREE_END_LOCAL.y))
	tiller_shaft.rotation_degrees = Vector3(-pitch_deg, 0.0, 0.0)
	tiller_assembly.add_child(tiller_shaft)

	tiller_grip = MeshInstance3D.new()
	var gm := SphereMesh.new()
	gm.radius = 0.032
	gm.height = 0.058
	tiller_grip.mesh = gm
	tiller_grip.material_override = wood
	tiller_grip.position = FREE_END_LOCAL
	tiller_assembly.add_child(tiller_grip)

	# Both hands on the free-end half of the stick — never straddling the pivot.
	hand_end = _make_hand(Color(0.96, 0.74, 0.58))
	hand_mid = _make_hand(Color(0.93, 0.70, 0.52))
	tiller_assembly.add_child(hand_end)
	tiller_assembly.add_child(hand_mid)

	hud = HelmHudScript.new()
	hud.build()
	add_child(hud)

	var start_scenario := 0
	var env_scenario := OS.get_environment("SAILSIM_CAPTURE_SCENARIO")
	if env_scenario != "":
		start_scenario = int(env_scenario)
	_load_scenario(start_scenario)

	if OS.get_environment("SAILSIM_CAPTURE_NO_HELP") == "1":
		help_on = false
		hud.set_help_visible(false)

	if OS.get_environment("SAILSIM_CAPTURE") == "1":
		_capture_later()


func _make_hand(color: Color) -> Node3D:
	var root := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.no_depth_test = true
	mat.render_priority = 11

	# Forearm comes from the windward/outboard side of the view toward the shaft.
	var forearm := MeshInstance3D.new()
	var fm := CapsuleMesh.new()
	fm.radius = 0.034
	fm.height = 0.28
	forearm.mesh = fm
	forearm.material_override = mat
	forearm.name = "Forearm"
	root.add_child(forearm)

	var palm := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.09, 0.04, 0.10)
	palm.mesh = pm
	palm.material_override = mat
	palm.position = Vector3(0.0, 0.0, 0.0)
	palm.name = "Palm"
	root.add_child(palm)

	for i in 4:
		var finger := MeshInstance3D.new()
		var fmesh := CapsuleMesh.new()
		fmesh.radius = 0.013
		fmesh.height = 0.08
		finger.mesh = fmesh
		finger.material_override = mat
		finger.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		finger.position = Vector3((i - 1.5) * 0.026, -0.005, -0.08)
		root.add_child(finger)
	return root


func _make_knee(color: Color) -> Node3D:
	var root := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.no_depth_test = true
	mat.render_priority = 9
	var thigh := MeshInstance3D.new()
	var tm := CapsuleMesh.new()
	tm.radius = 0.085
	tm.height = 0.38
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
	# Seat on the windward bench, looking inboard and slightly down across the cockpit.
	# Pivot stays aft/off-screen; free end of the tiller crosses the lap in the lower FOV.
	var look_inboard := -seat_side * 22.0
	camera.position = Vector3(seat_x, SEAT_Y, SEAT_Z)
	camera.rotation_degrees = Vector3(
		-14.0,
		look_inboard,
		rad_to_deg(-phys.heel) * 0.08 - seat_side * 1.5
	)
	knee.position = Vector3(seat_side * 0.22, -0.42, -0.12)
	knee.rotation_degrees = Vector3(8.0, -seat_side * 18.0, seat_side * 10.0)
	knee.scale = Vector3(1.15, 1.0, 1.0)


func _pose_tiller_visual() -> void:
	# Input moves the free end (hands). Assembly yaws about the stern pivot 1:1 with phys.tiller.
	# Heading still comes only from phys.step — never from this pose.
	# Match boat_visual: rotation.y = -tiller so +tiller swings free end to starboard (+X).
	var tiller_deg := rad_to_deg(phys.tiller)
	tiller_assembly.position = PIVOT_CAM + Vector3(-seat_side * 0.04, 0.0, 0.0)
	tiller_assembly.rotation_degrees = Vector3(6.0, -tiller_deg, seat_side * 1.2)

	# Positive tiller * seat_side = stick swings toward the windward seat = pull toward self.
	var toward_self := tiller_deg * seat_side
	var push_amt := clampf((-toward_self + 28.0) / 56.0, 0.0, 1.0)
	var pull_amt := 1.0 - push_amt

	# Both palms on the free-end half (t ≥ 0.70). Slight +Y so they sit on top of the shaft.
	# Spread them along the stick so both read as a two-handed grip ahead of the pivot.
	var on_shaft := Vector3(0.0, 0.04, 0.0)
	hand_end.position = FREE_END_LOCAL * 0.95 + on_shaft
	hand_mid.position = FREE_END_LOCAL * 0.72 + on_shaft
	hand_end.rotation_degrees = Vector3(8.0 + push_amt * 10.0, 0.0, -seat_side * 95.0)
	hand_mid.rotation_degrees = Vector3(6.0 + push_amt * 8.0, 0.0, -seat_side * 90.0)

	# Shoulders/arms: extend when pushing the stick away, retract when pulling it in.
	var reach := lerpf(0.10, 0.38, push_amt)
	var lift := lerpf(0.08, -0.04, push_amt)
	_pose_arm(hand_end, seat_side, reach, lift, push_amt, 1.4)
	_pose_arm(hand_mid, seat_side, reach * 0.9, lift + 0.02, push_amt, 1.3)
	hand_end.set_meta("pull_amt", pull_amt)


func _pose_arm(hand: Node3D, side: float, reach: float, lift: float, push_amt: float, palm_scale: float) -> void:
	var arm: MeshInstance3D = hand.get_node("Forearm")
	# Forearm comes from windward/outboard toward the shaft; longer on push.
	# Keep it offset so it does not paint over the whole stick length.
	arm.position = Vector3(side * (0.16 + reach), lift + 0.02, 0.06 + push_amt * 0.03)
	arm.rotation_degrees = Vector3(
		18.0 + push_amt * 16.0,
		-side * (18.0 + push_amt * 8.0),
		-side * lerpf(48.0, 72.0, push_amt)
	)
	arm.scale = Vector3(1.0, lerpf(0.85, 1.28, push_amt), 1.0)
	var palm: MeshInstance3D = hand.get_node("Palm")
	palm.scale = Vector3(palm_scale, 1.15, 1.2)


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
	# Push: stick away from windward seat (seat starboard → tiller to port).
	if OS.get_environment("SAILSIM_CAPTURE_PUSH") == "1":
		seat_side = 1.0
		seat_x = SEAT_X
		crossing = false
		phys.tiller = -deg_to_rad(28.0)
		phys.tiller_rate = 0.0
		phys.helm_held = true
		_pose_camera_seat()
		_pose_tiller_visual()
		boat.update_from(phys, 0.0)
		hud.refresh(phys, str(scenarios[scenario_index].name), scenarios, scenario_index)
		# Draw only — avoid process_frame which would release the tiller via _read_helm.
		await RenderingServer.frame_post_draw
		print("CAPTURE_PUSH tiller_deg=", rad_to_deg(phys.tiller), " seat_side=", seat_side)
	# Pull: stick toward windward seat (seat starboard → tiller to starboard).
	if OS.get_environment("SAILSIM_CAPTURE_PULL") == "1":
		seat_side = 1.0
		seat_x = SEAT_X
		crossing = false
		phys.tiller = deg_to_rad(28.0)
		phys.tiller_rate = 0.0
		phys.helm_held = true
		_pose_camera_seat()
		_pose_tiller_visual()
		boat.update_from(phys, 0.0)
		hud.refresh(phys, str(scenarios[scenario_index].name), scenarios, scenario_index)
		await RenderingServer.frame_post_draw
		print("CAPTURE_PULL tiller_deg=", rad_to_deg(phys.tiller), " seat_side=", seat_side)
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
	# Re-apply capture pose immediately before the shot so a late physics tick cannot release the tiller.
	if OS.get_environment("SAILSIM_CAPTURE_PUSH") == "1":
		phys.tiller = -deg_to_rad(28.0)
		phys.tiller_rate = 0.0
		phys.helm_held = true
		_pose_camera_seat()
		_pose_tiller_visual()
		boat.update_from(phys, 0.0)
		hud.refresh(phys, str(scenarios[scenario_index].name), scenarios, scenario_index)
	elif OS.get_environment("SAILSIM_CAPTURE_PULL") == "1":
		phys.tiller = deg_to_rad(28.0)
		phys.tiller_rate = 0.0
		phys.helm_held = true
		_pose_camera_seat()
		_pose_tiller_visual()
		boat.update_from(phys, 0.0)
		hud.refresh(phys, str(scenarios[scenario_index].name), scenarios, scenario_index)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := OS.get_environment("SAILSIM_CAPTURE_PATH")
	if path == "":
		path = "/tmp/sailsim-capture.png"
	img.save_png(path)
	get_tree().quit()
