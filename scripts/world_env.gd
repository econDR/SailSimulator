class_name WorldEnv
extends Node3D

## Lightweight Garda-like sea, lighthouse, rocks, and coastline.


func build() -> void:
	var sea := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(2200.0, 2200.0)
	plane.subdivide_width = 120
	plane.subdivide_depth = 120
	sea.mesh = plane
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec3 deep_color : source_color = vec3(0.04, 0.20, 0.32);
uniform vec3 shallow_color : source_color = vec3(0.14, 0.42, 0.52);
void vertex() {
	float w1 = sin(VERTEX.x * 0.08 + TIME * 0.9) * 0.14;
	float w2 = cos(VERTEX.z * 0.07 + TIME * 0.7) * 0.11;
	float w3 = sin((VERTEX.x + VERTEX.z) * 0.045 + TIME * 1.3) * 0.06;
	VERTEX.y += w1 + w2 + w3;
	NORMAL = normalize(vec3(-0.08 * cos(VERTEX.x * 0.08 + TIME * 0.9), 1.0, 0.07 * sin(VERTEX.z * 0.07 + TIME * 0.7)));
}
void fragment() {
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	ALBEDO = mix(deep_color, shallow_color, fresnel * 0.55);
	ROUGHNESS = mix(0.18, 0.42, fresnel);
	METALLIC = 0.02;
	SPECULAR = 0.55;
	EMISSION = shallow_color * fresnel * 0.05;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	sea.material_override = mat
	sea.position = Vector3(0.0, -0.02, 0.0)
	add_child(sea)

	_island(Vector3(95.0, 0.0, -150.0))
	_lighthouse(Vector3(95.0, 0.0, -150.0))
	_rock(Vector3(-42.0, 0.0, -72.0), 4.8)
	_rock(Vector3(-50.0, 0.0, -64.0), 2.8)
	_rock(Vector3(38.0, 0.0, 82.0), 3.4)
	_rock(Vector3(28.0, 0.0, 90.0), 1.8)
	_coast()

	# Soft sun + cool fill: readable hull edges and water without a heavy post stack.
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, 35.0, 0.0)
	sun.light_color = Color(1.0, 0.97, 0.90)
	sun.light_energy = 1.45
	sun.shadow_enabled = false
	add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-18.0, -125.0, 0.0)
	fill.light_color = Color(0.58, 0.74, 0.92)
	fill.light_energy = 0.42
	fill.shadow_enabled = false
	add_child(fill)

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.52, 0.70, 0.84)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.58, 0.72, 0.82)
	e.ambient_light_energy = 0.58
	e.fog_enabled = true
	e.fog_light_color = Color(0.70, 0.81, 0.90)
	e.fog_density = 0.0012
	e.fog_aerial_perspective = 0.42
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.08
	e.glow_enabled = false
	env.environment = e
	add_child(env)


func _island(pos: Vector3) -> void:
	var m := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 9.0
	mesh.bottom_radius = 18.0
	mesh.height = 5.0
	m.mesh = mesh
	m.material_override = _mat(Color(0.42, 0.40, 0.30))
	m.position = pos + Vector3(0.0, 1.4, 0.0)
	add_child(m)
	var scrub := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 7.0
	sm.height = 5.0
	scrub.mesh = sm
	scrub.material_override = _mat(Color(0.28, 0.38, 0.24))
	scrub.position = pos + Vector3(0.0, 4.0, 0.0)
	scrub.scale = Vector3(1.2, 0.55, 1.0)
	add_child(scrub)


func _lighthouse(pos: Vector3) -> void:
	var tower := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 1.2
	mesh.bottom_radius = 1.85
	mesh.height = 17.0
	tower.mesh = mesh
	tower.material_override = _mat(Color(0.94, 0.94, 0.92))
	tower.position = pos + Vector3(0.0, 10.5, 0.0)
	add_child(tower)
	var band := MeshInstance3D.new()
	var band_mesh := CylinderMesh.new()
	band_mesh.top_radius = 1.45
	band_mesh.bottom_radius = 1.55
	band_mesh.height = 2.4
	band.mesh = band_mesh
	band.material_override = _mat(Color(0.72, 0.14, 0.12))
	band.position = pos + Vector3(0.0, 12.0, 0.0)
	add_child(band)
	var lamp := MeshInstance3D.new()
	var lamp_mesh := SphereMesh.new()
	lamp_mesh.radius = 0.75
	lamp_mesh.height = 1.5
	lamp.mesh = lamp_mesh
	var lm := _mat(Color(1.0, 0.93, 0.6))
	lm.emission_enabled = true
	lm.emission = Color(1.0, 0.85, 0.45)
	lm.emission_energy_multiplier = 1.6
	lamp.material_override = lm
	lamp.position = pos + Vector3(0.0, 19.2, 0.0)
	add_child(lamp)


func _rock(pos: Vector3, size: float) -> void:
	var m := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = size
	mesh.height = size * 1.35
	m.mesh = mesh
	m.material_override = _mat(Color(0.36, 0.34, 0.31))
	m.position = pos + Vector3(0.0, size * 0.12, 0.0)
	m.scale = Vector3(1.25, 0.65, 1.05)
	add_child(m)


func _coast() -> void:
	var m := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(480.0, 10.0, 36.0)
	m.mesh = mesh
	m.material_override = _mat(Color(0.40, 0.44, 0.30))
	m.position = Vector3(30.0, 2.5, -340.0)
	add_child(m)
	var hill := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(200.0, 22.0, 48.0)
	hill.mesh = hm
	hill.material_override = _mat(Color(0.32, 0.40, 0.26))
	hill.position = Vector3(-90.0, 9.0, -360.0)
	add_child(hill)
	var ridge := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(140.0, 28.0, 30.0)
	ridge.mesh = rm
	ridge.material_override = _mat(Color(0.30, 0.36, 0.28))
	ridge.position = Vector3(120.0, 12.0, -380.0)
	add_child(ridge)


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.82
	return m
