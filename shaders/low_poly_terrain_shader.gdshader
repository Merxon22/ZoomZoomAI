shader_type spatial;

uniform float slope_threshold : hint_range(0.0, 1.0) = 0.75;
uniform vec4 plateau_color : source_color;
uniform vec4 cliff_color : source_color;
uniform float sand_height;
uniform vec4 sand_color: source_color;

void fragment() {
	vec3 world_normal = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).rgb;
	vec4 above_sand_albedo = mix(cliff_color, plateau_color, step(slope_threshold, world_normal.y));
	vec3 world_position = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).rgb;
	vec4 final_albedo = mix(sand_color, above_sand_albedo, step(sand_height, world_position.y));
	ALBEDO = final_albedo.rgb;
	ROUGHNESS = 1.0;
}