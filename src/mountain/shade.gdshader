shader_type canvas_item;
// Things in the mountain (spec 05 §8): deeper ones darker, the edge where the crew digs lit by the low
// sun. Every corner of a thing's mesh knows its palette colour (UV.x) and whether it lies on the top or
// left edge (UV.y, see PixelArt.Edge). Each thing in a ThingBatch says how deep it lies in its custom
// data: r = darker steps / 4, g = its top sees the sky, b = its left side does.
// The darker colour comes from a table of the palette, so every pixel stays one of the 32 colours.

uniform sampler2D shades : filter_nearest, repeat_disable;
uniform float steps = 5.0;

const vec3 TOP_LIGHT = vec3(0.996, 0.906, 0.380);
const vec3 SIDE_LIGHT = vec3(0.996, 0.682, 0.204);

void vertex() {
	float darker = round(INSTANCE_CUSTOM.r * 4.0);
	float edge = round(UV.y * 2.0);
	vec3 colour = textureLod(shades, vec2(UV.x, (darker + 0.5) / steps), 0.0).rgb;
	if (edge == 1.0 && INSTANCE_CUSTOM.g > 0.5) {
		colour = TOP_LIGHT;
	} else if (edge == 2.0 && INSTANCE_CUSTOM.b > 0.5) {
		colour = SIDE_LIGHT;
	}
	COLOR = vec4(colour, COLOR.a);
}
