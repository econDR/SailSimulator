class_name WorldEnv
extends Node3D

## Minimal sea, lighthouse, rocks, and a low coastline.


func build() -> void:
	var sea := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1800.0, 1800.0)
	plane.subdivide_width = 80
	plane.subdivide_depth = 80
	sea.mesh = plane
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled;
void vertex() {
	float w = sin(VERTEX.x * 0.11 + TIME * 1.1) * 0.16 + cos(VERTEX.z * 0.09 + TIME * 0.8) * 0.12;
	VERTEX.y += w;
}
void fragment() {
	ALBEDO = vec3(0.07, 0.27, 0.40);
	ROUGHNESS = 0.28;
	METALLIC = 0.04;
	SPECULAR = 0.4;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	sea.material_override = mat
	sea.position = Vector3(0.0, -0.05, 0.0)
	add_child(sea)

	_island(Vector3(90.0, 0.0, -140.0))
	_lighthouse(Vector3(90.0, 0.0, -140.0))
	_rock(Vector3(-40.0, 0.0, -70.0), 4.5)
	_rock(Vector3(-48.0, 0.0, -62.0), 2.6)
	_rock(Vector3(36.0, 0.0, 80.0), 3.2)
	_coast()

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, 35.0, 0.0)
	sun.light_energy = 1.15
	sun.shadow_enabled = false
	add_child(sun)

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.62, 0.76, 0.86)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.78, 0.84)
	e.ambient_light_energy = 0.7
	e.fog_enabled = true
	e.fog_light_color = Color(0.7, 0.8, 0.88)
	e.fog_density = 0.0018
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)


func _island(pos: Vector3) -> void:
	var m := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 10.0
	mesh.bottom_radius = 16.0
	mesh.height = 4.0
	m.mesh = mesh
	m.material_override = _mat(Color(0.45, 0.42, 0.32))
	m.position = pos + Vector3(0.0, 1.2, 0.0)
	add_child(m)


func _lighthouse(pos: Vector3) -> void:
	var tower := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 1.3
	mesh.bottom_radius = 1.8
	mesh.height = 16.0
	tower.mesh = mesh
	tower.material_override = _mat(Color(0.92, 0.92, 0.90))
	tower.position = pos + Vector3(0.0, 10.0, 0.0)
	add_child(tower)
	var band := MeshInstance3D.new()
	var band_mesh := CylinderMesh.new()
	band_mesh.top_radius = 1.55
	band_mesh.bottom_radius = 1.65
	band_mesh.height = 2.2
	band.mesh = band_mesh
	band.material_override = _mat(Color(0.7, 0.15, 0.12))
	band.position = pos + Vector3(0.0, 11.5, 0.0)
	add_child(band)
	var lamp := MeshInstance3D.new()
	var lamp_mesh := SphereMesh.new()
	lamp_mesh.radius = 0.7
	lamp_mesh.height = 1.4
	lamp.mesh = lamp_mesh
	var lm := _mat(Color(1.0, 0.92, 0.55))
	lm.emission_enabled = true
	lm.emission = Color(1.0, 0.85, 0.4)
	lm.emission_energy_multiplier = 2.2
	lamp.material_override = lm
	lamp.position = pos + Vector3(0.0, 18.4, 0.0)
	add_child(lamp)


func _rock(pos: Vector3, size: float) -> void:
	var m := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = size
	mesh.height = size * 1.3
	m.mesh = mesh
	m.material_override = _mat(Color(0.38, 0.36, 0.33))
	m.position = pos + Vector3(0.0, size * 0.15, 0.0)
	m.scale = Vector3(1.2, 0.7, 1.0)
	add_child(m)


func _coast() -> void:
	var m := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(420.0, 8.0, 28.0)
	m.mesh = mesh
	m.material_override = _mat(Color(0.42, 0.46, 0.32))
	m.position = Vector3(40.0, 2.0, -320.0)
	add_child(m)
	var hill := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(180.0, 18.0, 40.0)
	hill.mesh = hm
	hill.material_override = _mat(Color(0.36, 0.42, 0.28))
	hill.position = Vector3(-80.0, 8.0, -340.0)
	add_child(hill)


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	return m
