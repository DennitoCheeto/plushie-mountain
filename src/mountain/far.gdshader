shader_type canvas_item;
// The mountain seen from far away: every texel is one cell (its thing's colour, or clear for air),
// drawn as a soft lump on the dark behind. Open sides show the lump's round edge. When a cell gets
// only a few pixels on screen, the lumps fade into flat colour so that nothing flickers.

uniform vec4 behind : source_color = vec4(0.09, 0.07, 0.19, 1.0);

// `texel` is what lies at `cell`, fetched with the cell clamped into the picture.
bool is_open(vec4 texel, ivec2 cell, ivec2 size) {
	if (cell.x < 0 || cell.y < 0 || cell.x >= size.x || cell.y >= size.y) {
		return cell.y < 0 || cell.x < 0;
	}
	return texel.a < 0.5;
}

void fragment() {
	ivec2 size = textureSize(TEXTURE, 0);
	vec2 at = UV * vec2(size);
	ivec2 cell = ivec2(floor(at));
	vec4 here = texelFetch(TEXTURE, cell, 0);
	if (here.a < 0.5) {
		discard;
	}
	vec2 local = fract(at) - 0.5;
	// Cells per screen pixel: above about a third, a lump is too small to show.
	float per_pixel = fwidth(at.x);
	float detail = 1.0 - smoothstep(0.18, 0.4, per_pixel);
	float d = length(local * vec2(1.0, 1.12));
	float edge = max(per_pixel, 0.02);
	float lump = 1.0 - smoothstep(0.5 - edge, 0.5 + edge, d);
	// A little light from above on each lump.
	vec3 lit = here.rgb * (1.08 - 0.3 * (local.y + 0.5));
	vec3 col = mix(behind.rgb, lit, mix(1.0, lump, detail));
	float alpha = 1.0;
	ivec2 open_up_at = cell + ivec2(0, -1);
	bool open_up = is_open(texelFetch(TEXTURE, clamp(open_up_at, ivec2(0), size - 1), 0), open_up_at, size);
	ivec2 open_left_at = cell + ivec2(-1, 0);
	bool open_left = is_open(texelFetch(TEXTURE, clamp(open_left_at, ivec2(0), size - 1), 0), open_left_at, size);
	ivec2 open_right_at = cell + ivec2(1, 0);
	bool open_right = is_open(texelFetch(TEXTURE, clamp(open_right_at, ivec2(0), size - 1), 0), open_right_at, size);
	if ((open_up && local.y < 0.0) || (open_left && local.x < 0.0) || (open_right && local.x > 0.0)) {
		alpha = mix(1.0, lump, detail);
	}
	COLOR = vec4(col, alpha);
}
