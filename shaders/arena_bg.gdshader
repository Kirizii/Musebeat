shader_type canvas_item;

uniform float bass_intensity : hint_range(0.0, 2.0) = 0.0;
uniform vec4 bg_color : source_color = vec4(0.015, 0.012, 0.038, 1.0);
uniform vec4 grid_color : source_color = vec4(0.0, 0.85, 1.0, 1.0);
uniform vec4 accent_color : source_color = vec4(0.85, 0.15, 0.95, 1.0);
uniform float grid_density : hint_range(2.0, 24.0) = 7.0;
uniform float warp_strength : hint_range(0.0, 0.5) = 0.09;

void fragment() {
	float aspect = SCREEN_PIXEL_SIZE.y / max(SCREEN_PIXEL_SIZE.x, 0.0001);
	vec2 centered = (UV - 0.5) * 2.0;
	vec2 p = vec2(centered.x * aspect, centered.y);
	float dist = length(p);

	// Subtle barrel/perspective warp + gentle bass-reactive ripple
	float pulse = clamp(bass_intensity, 0.0, 2.0);
	float ripple = sin(dist * 9.0 - TIME * 3.5) * 0.012 * pulse;
	float warp_factor = 1.0 + (warp_strength + 0.04 * pulse) * dot(p, p) + ripple;
	vec2 warped = p * warp_factor;

	// Subtle slow drift so the cyber-arena feels alive
	vec2 grid_uv = warped * grid_density + vec2(0.0, TIME * 0.08);

	// Anti-aliased primary neon grid
	vec2 grid_deriv = fwidth(grid_uv);
	vec2 grid_dist = abs(fract(grid_uv - 0.5) - 0.5) / max(grid_deriv, vec2(0.0001));
	float line_primary = 1.0 - min(min(grid_dist.x, grid_dist.y), 1.0);

	// Subtle secondary sub-grid (2x finer)
	vec2 sub_uv = grid_uv * 2.0;
	vec2 sub_deriv = fwidth(sub_uv);
	vec2 sub_dist = abs(fract(sub_uv - 0.5) - 0.5) / max(sub_deriv, vec2(0.0001));
	float line_sub = 1.0 - min(min(sub_dist.x, sub_dist.y), 1.0);

	// Gradient blend between cyan and magenta
	float color_mix = 0.5 + 0.5 * sin(warped.x * 0.9 + warped.y * 0.7 + TIME * 0.4);
	vec3 neon_rgb = mix(grid_color.rgb, accent_color.rgb, color_mix * 0.55);

	// Brightness pulsation driven by bass_intensity (overbright > 1.0 for HDR glow)
	float glow_boost = 0.75 + pulse * 1.15;
	float radial_fade = smoothstep(2.2, 0.15, dist);

	vec3 base_bg = bg_color.rgb + accent_color.rgb * (0.035 + 0.04 * pulse) * exp(-dist * 1.4);
	vec3 sub_contribution = neon_rgb * line_sub * (0.14 + 0.16 * pulse) * radial_fade;
	vec3 primary_contribution = neon_rgb * line_primary * glow_boost * radial_fade;

	// Subtle vignette at screen borders
	float vignette = smoothstep(2.0, 0.45, dist);
	vec3 final_rgb = (base_bg + sub_contribution + primary_contribution) * mix(0.45, 1.0, vignette);

	COLOR = vec4(final_rgb, 1.0);
}
