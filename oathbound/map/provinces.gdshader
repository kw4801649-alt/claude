shader_type canvas_item;

uniform sampler2D ids : filter_nearest;
uniform sampler2D colours : filter_nearest;
uniform int selected = 0;
uniform float line_width = 1.5;
uniform vec2 pad = vec2(0.0);

int id_at(vec2 uv) {
	vec4 t = texture(ids, uv);
	return int(t.r * 255.0 + 0.5) + 256 * int(t.g * 255.0 + 0.5);
}

vec4 colour_of(int id) {
	return texelFetch(colours, ivec2(id, 0), 0);
}

void fragment() {
	if (UV.x < pad.x || UV.y < pad.y || UV.x >= 1.0 - pad.x || UV.y >= 1.0 - pad.y) discard;
	vec4 base = texture(TEXTURE, UV);
	int id = id_at(UV);
	if (id > 0) {
		vec4 mine = colour_of(id);
		vec2 step_size = TEXTURE_PIXEL_SIZE * line_width;
		bool border = false;
		bool realm = false;
		bool near_realm = false;
		for (int i = 0; i < 4; i++) {
			vec2 dir = i < 2 ? vec2(float(i * 2 - 1), 0.0) : vec2(0.0, float((i - 2) * 2 - 1));
			int other = id_at(UV + dir * step_size);
			if (other != id && other > 0) {
				border = true;
				if (distance(colour_of(other).rgb, mine.rgb) > 0.02) realm = true;
			}
			int far = id_at(UV + dir * step_size * 5.0);
			if (far > 0 && distance(colour_of(far).rgb, mine.rgb) > 0.02) near_realm = true;
		}
		float strength = mine.a * (near_realm ? 1.45 : 1.0);
		base.rgb = mix(base.rgb, mine.rgb, clamp(strength, 0.0, 0.85));
		if (realm) base.rgb = mix(base.rgb, vec3(0.13, 0.09, 0.05), 0.82);
		else if (border) base.rgb = mix(base.rgb, vec3(0.16, 0.11, 0.07), 0.45);
		if (id == selected) base.rgb = mix(base.rgb, vec3(1.0, 0.93, 0.6), border ? 0.9 : 0.25);
	}
	COLOR = base;
}
