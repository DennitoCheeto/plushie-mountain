shader_type canvas_item;
// The mountain and its pit seen from far away (`FarMountain`): every cell is drawn as a soft lump in
// its thing's colour on the dark behind. Open sides show the lump's round edge. When a cell gets
// only a few pixels on screen, the lumps fade into flat colour so that nothing flickers.
//
// `cells` holds one row of pixels per column (from -apron), one pixel per cell from the column's
// floor up: the thing's id in the first three bytes, the last byte 255 for air, 1 for the clock and
// 2 + its picture's column for a find. The colour is worked out from the id exactly like
// `ThingLook.far_slot` and `ThingLook.far_steps` do, with `MountainGrid.noise_of`: keep them in step.

uniform sampler2D cells : filter_nearest;
uniform sampler2D patches : filter_nearest;
uniform sampler2D colours : filter_nearest;
uniform vec4 behind : source_color = vec4(0.09, 0.07, 0.19, 1.0);
uniform int columns = 1;
uniform int apron = 0;
uniform int rows = 1;
uniform int pit_rows = 0;
uniform int seed_number = 0;
uniform int heavy_first_column = 0;
uniform int heavy_per_mille = 0;
uniform int pit_heavy_per_mille = 0;
uniform int things = 1;
uniform int junk_count = 1;
uniform int heavy_count = 1;
uniform int junk_slots[64];
uniform int far_steps[5];
uniform int pit_steps = 2;
uniform int shade_steps = 5;

uint noise(int x, int y, int salt) {
	uint h = uint(x) * 374761393u + uint(y) * 668265263u + uint(salt) * 1103515245u
			+ uint(seed_number) * 1597334677u;
	h = (h ^ (h >> 15u)) * 739982445u;
	h = (h ^ (h >> 12u)) * 695872825u;
	return h ^ (h >> 15u);
}

int floor_row(int column) {
	return column >= 0 ? -pit_rows : 0;
}

// The four bytes the picture holds for a cell, or -1 in the last one outside it.
ivec4 bytes_at(int column, int row) {
	int index = row - floor_row(column);
	if (column < -apron || column >= columns || index < 0 || index >= rows + pit_rows) {
		return ivec4(0, 0, 0, -1);
	}
	vec4 texel = texelFetch(cells, ivec2(index, column + apron), 0);
	return ivec4(round(texel * 255.0));
}

bool is_open(int column, int row) {
	if (column >= columns) {
		return false;
	}
	if (column < -apron) {
		return row >= 0;
	}
	if (row < floor_row(column)) {
		return false;
	}
	ivec4 here = bytes_at(column, row);
	return here.a == 255 || here.a < 0;
}

int pit_darker(int row) {
	if (row >= 0 || pit_rows == 0) {
		return 0;
	}
	return min(1 + (-row - 1) * pit_steps / pit_rows, pit_steps);
}

vec3 colour_of(ivec4 here, int row) {
	int id = here.r + here.g * 256 + here.b * 65536;
	int ox = id % columns;
	int oy = id / columns - pit_rows;
	int slot;
	if (here.a >= 2) {
		return texelFetch(colours, ivec2(here.a - 2, 0), 0).rgb;
	} else if (here.a == 1) {
		slot = things + heavy_count;
	} else {
		int per_mille = heavy_per_mille;
		if (oy < 0 && pit_rows > 0) {
			per_mille += pit_heavy_per_mille * -oy / pit_rows;
		}
		bool heavy = ox >= heavy_first_column && noise(ox, oy, 9) % 1000u < uint(per_mille);
		if (heavy) {
			slot = things + int(noise(ox, oy, 10) % uint(heavy_count));
		} else {
			int kind = int(noise(ox, oy, 2) % uint(junk_count));
			slot = junk_slots[kind * 2 + int(noise(ox, oy, 11) % 2u)];
		}
	}
	float patch = texelFetch(patches, ivec2(ox, oy + pit_rows), 0).r;
	patch = (patch * 2.0 - 1.0) * 1.6 + 0.5;
	float chance = float(noise(ox, oy, 6) % 100u) / 100.0 - 0.5;
	int tint = clamp(int((patch + chance * 0.35) * 5.0), 0, 4);
	int steps = min(far_steps[tint] + pit_darker(row), shade_steps - 1);
	return texelFetch(colours, ivec2(slot, steps), 0).rgb;
}

void fragment() {
	vec2 at = UV * vec2(float(apron + columns), float(rows + pit_rows));
	int column = int(floor(at.x)) - apron;
	int row = rows - 1 - int(floor(at.y));
	ivec4 here = bytes_at(column, row);
	if (here.a == 255 || here.a < 0) {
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
	vec3 lit = colour_of(here, row) * (1.08 - 0.3 * (local.y + 0.5));
	vec3 col = mix(behind.rgb, lit, mix(1.0, lump, detail));
	float alpha = 1.0;
	bool open_up = is_open(column, row + 1);
	bool open_left = is_open(column - 1, row);
	bool open_right = is_open(column + 1, row);
	if ((open_up && local.y < 0.0) || (open_left && local.x < 0.0) || (open_right && local.x > 0.0)) {
		alpha = mix(1.0, lump, detail);
	}
	COLOR = vec4(col, alpha);
}
