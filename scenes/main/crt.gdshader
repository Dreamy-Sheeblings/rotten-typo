
shader_type canvas_item;
render_mode unshaded, skip_vertex_transform;

// ==========================================
// SCREEN CURVATURE
// ==========================================
group_uniforms Curvature;

uniform float curvature : hint_range(1.0, 20.0, 0.1) = 7.0;

// ==========================================
// SCANLINES
// ==========================================
group_uniforms Scanlines;

uniform float scanline_intensity : hint_range(0.0, 1.0, 0.01) = 0.1;
uniform float scanline_frequency : hint_range(10.0, 500.0, 1.0) = 180.0;

// ==========================================
// VIGNETTE
// ==========================================
group_uniforms Vignette;

uniform float vignette_multiplier : hint_range(0.0, 5.0, 0.05) = 2.0;
uniform float vignette_strength : hint_range(0.1, 5.0, 0.1) = 3.0;

// ==========================================
// SCREEN TEXTURE
// ==========================================
group_uniforms Screen;

uniform float texture_lod : hint_range(0.0, 5.0, 0.1) = 0.2;

uniform sampler2D screen_texture :
	hint_screen_texture, filter_linear_mipmap;


void fragment() {
	vec2 centered_uv = SCREEN_UV * 2.0 - 1.0;

	// Screen curvature
	vec2 uv_offset = centered_uv.yx / curvature;
	vec2 warped_uv = centered_uv + centered_uv * uv_offset * uv_offset;

	// Screen boundaries
	float cutoff =
		step(abs(warped_uv.x), 1.0) *
		step(abs(warped_uv.y), 1.0);

	// Scanlines
	float scanline_value =
		sin(2.0 * warped_uv.y * scanline_frequency)
		* scanline_intensity + (1.0 - scanline_intensity);

	// Vignette
	float vignette = length(
		pow(abs(centered_uv), vec2(4.0)) / vignette_strength
	);

	// Final screen color
	vec3 screen_color = textureLod(
		screen_texture,
		(warped_uv + 1.0) / 2.0,
		texture_lod
	).rgb;

	screen_color *= cutoff;
	screen_color *= scanline_value;
	screen_color -= vignette * vignette_multiplier;

	COLOR = vec4(screen_color, 1.0);
}
