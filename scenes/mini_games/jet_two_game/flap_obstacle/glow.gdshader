shader_type canvas_item;

// Glint sweep for items, cards, UI and collectibles. Animate `progress` from 0 to 1,
// or set `auto_speed` above 0 and it sweeps by itself, pausing between sweeps.
group_uniforms Shine;
uniform vec2 sheet_frames = vec2(1.0, 1.0);   // a sprite sheet: its hframes and vframes, so the effect works per frame
uniform vec4 shine_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float progress : hint_range(-0.5, 1.5) = 0.55;
uniform float width : hint_range(0.01, 0.6) = 0.16;
uniform float angle : hint_range(-1.57, 1.57) = 0.6;
uniform float intensity : hint_range(0.0, 2.0) = 1.1;
group_uniforms Variations;
uniform float bands : hint_range(1.0, 3.0, 1.0) = 1.0;       // 1 to 3 parallel bands
uniform float band_gap : hint_range(0.02, 0.5) = 0.12;       // distance between bands
uniform float band_falloff : hint_range(0.0, 1.0) = 0.45;    // how much thinner / fainter each extra band is
uniform float hardness : hint_range(0.0, 1.0) = 0.0;         // 0 soft glow, 1 crisp stylised stripe
uniform vec4 tail_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);  // colour at the edges of the band
group_uniforms Auto;
uniform float auto_speed : hint_range(0.0, 3.0) = 0.0;       // sweeps per second, 0 = use progress
uniform float auto_pause : hint_range(0.0, 3.0) = 1.0;       // seconds between sweeps

group_uniforms Glow_Outline;
uniform vec4 outline_color : source_color = vec4(0.35, 0.8, 1.0, 1.0);
uniform float outline_width : hint_range(0.0, 16.0) = 4.0;  // width in texture pixels
uniform float outline_intensity : hint_range(0.0, 4.0) = 1.0;

varying vec4 vertex_tint;   // modulate and self_modulate, applied at the end

void vertex() {
	vertex_tint = COLOR;
}

void fragment() {
	vec4 col = texture(TEXTURE, UV);
	// Expand the source alpha around the sprite to create a soft outer halo.
	float halo = 0.0;
	if (outline_width > 0.0 && outline_intensity > 0.0) {
		vec2 px = TEXTURE_PIXEL_SIZE * outline_width;
		float nearby_alpha = 0.0;
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.785398;
			vec2 direction = vec2(cos(a), sin(a));
			nearby_alpha = max(nearby_alpha, texture(TEXTURE, UV + direction * px).a);
			nearby_alpha = max(nearby_alpha, texture(TEXTURE, UV + direction * px * 0.55).a);
		}
		halo = max(nearby_alpha - col.a, 0.0) * outline_color.a * outline_intensity;
		halo = clamp(halo, 0.0, 1.0);
	}
	float p = progress;
	if (auto_speed > 0.0) {
		float period = 1.0 / auto_speed + auto_pause;
		p = mod(TIME, period) * auto_speed;   // 0 to 1 in one sweep, then off the sprite while it waits
	}
	// the UV inside the current frame (1 x 1: the whole texture, as before)
	vec2 fuv = UV * sheet_frames - min(floor(UV * sheet_frames), sheet_frames - 1.0);
	float d = fuv.x * cos(angle) + fuv.y * sin(angle);
	// progress 0: the bands have not reached the sprite yet; 1: the last one has left it,
	// whatever the angle (d runs from dmin to dmax across the sprite)
	float dmin = min(0.0, cos(angle)) + min(0.0, sin(angle));
	float dmax = max(0.0, cos(angle)) + max(0.0, sin(angle));
	float trail = (bands - 1.0) * (band_gap + width) + width;
	float lead = mix(dmin - width, dmax + trail, p);
	float aa = fwidth(d) + 1e-4;
	float glow = 0.0;
	vec3 tint = vec3(0.0);
	for (int i = 0; i < 3; i++) {
		if (float(i) >= bands) break;
		float fi = float(i);
		float w = width * pow(1.0 - band_falloff * 0.6, fi);
		float x = abs(d - (lead - fi * (band_gap + width)));
		float soft = 1.0 - smoothstep(0.0, w, x);
		float hard = 1.0 - smoothstep(w * 0.55 - aa, w * 0.55 + aa, x);
		float b = mix(soft, hard, hardness) * pow(1.0 - band_falloff, fi);
		if (b > glow) {
			glow = b;
			tint = mix(tail_color.rgb, shine_color.rgb, mix(soft, 1.0, hardness));
		}
	}
	col.rgb += tint * glow * intensity * col.a;
	float out_alpha = col.a + halo * (1.0 - col.a);
	col.rgb = (col.rgb * col.a + outline_color.rgb * halo * (1.0 - col.a)) / max(out_alpha, 1e-4);
	col.a = out_alpha;
	COLOR = col;
	COLOR *= vertex_tint;
}
