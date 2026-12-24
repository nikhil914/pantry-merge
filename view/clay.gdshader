shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
// One material for everything on the board. The vertex colour carries the paint and, in its alpha,
// how rough it is: 1 is matte clay, wood or bread, lower is a satin glaze, glass or jam.

uniform vec3 tint : source_color = vec3(1.0);
uniform float matte : hint_range(0.0, 1.0) = 0.86;

void vertex() {
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
	}
}

void fragment() {
	ALBEDO = COLOR.rgb * tint;
	ROUGHNESS = min(COLOR.a, matte);
	SPECULAR = mix(0.5, 0.2, smoothstep(0.45, 0.8, COLOR.a));
}
