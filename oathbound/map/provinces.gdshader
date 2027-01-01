shader_type canvas_item;

uniform sampler2D ids : filter_nearest;
uniform sampler2D colours : filter_nearest;
uniform int selected = 0;
uniform vec2 pad = vec2(0.0);
// Where this picture sits inside the id picture: offset, then size, both in id UVs.
uniform vec4 ids_rect = vec4(0.0, 0.0, 1.0, 1.0);

int id_at(ivec2 at, ivec2 size) {
	vec4 t = texelFetch(ids, clamp(at, ivec2(0), size - 1), 0);
	return int(t.r * 255.0 + 0.5) + 256 * int(t.g * 255.0 + 0.5);
}

vec4 colour_of(int id) {
	return texelFetch(colours, ivec2(id, 0), 0);
}

void fragment() {
	if (UV.x < pad.x || UV.y < pad.y || UV.x >= 1.0 - pad.x || UV.y >= 1.0 - pad.y) discard;
	vec4 base = texture(TEXTURE, UV);
	ivec2 size = textureSize(ids, 0);
	vec2 t = (ids_rect.xy + UV * ids_rect.zw) * vec2(size) - 0.5;
	ivec2 corner = ivec2(floor(t));
	vec2 f = t - floor(t);
	// The four nearest texels vote, which turns stair-stepped edges into smooth curves.
	ivec4 near = ivec4(id_at(corner, size), id_at(corner + ivec2(1, 0), size),
		id_at(corner + ivec2(0, 1), size), id_at(corner + ivec2(1, 1), size));
	vec4 weight = vec4((1.0 - f.x) * (1.0 - f.y), f.x * (1.0 - f.y), (1.0 - f.x) * f.y, f.x * f.y);
	int id = near.x;
	float share = 0.0;
	for (int i = 0; i < 4; i++) {
		float total = dot(weight, vec4(equal(near, ivec4(near[i]))));
		if (total > share) {
			share = total;
			id = near[i];
		}
	}
	if (id > 0) {
		vec4 mine = colour_of(id);
		float per_texel = 1.0 / max(max(fwidth(t.x), fwidth(t.y)), 0.0001);  // screen pixels in a texel
		bool realm = false;
		bool county = false;
		for (int i = 0; i < 4; i++) {
			if (near[i] != id && near[i] > 0) {
				county = true;
				if (distance(colour_of(near[i]).rgb, mine.rgb) > 0.02) realm = true;
			}
		}
		float edge = (share - 0.5) * per_texel;  // screen pixels from the border
		// Far out a texel is smaller than a line; look a fixed distance across the screen instead.
		float reach = 2.0 / per_texel;
		bool near_realm = false;
		for (int i = 0; i < 4; i++) {
			vec2 dir = i < 2 ? vec2(float(i * 2 - 1), 0.0) : vec2(0.0, float((i - 2) * 2 - 1));
			if (reach > 0.75) {
				int close = id_at(ivec2(round(t + dir * reach)), size);
				if (close != id && close > 0) {
					county = true;
					edge = min(edge, 0.8);
					if (distance(colour_of(close).rgb, mine.rgb) > 0.02) realm = true;
				}
			}
			int far = id_at(ivec2(round(t + dir * max(reach * 5.0, 1.5))), size);
			if (far > 0 && distance(colour_of(far).rgb, mine.rgb) > 0.02) near_realm = true;
		}
		base.rgb = mix(base.rgb, base.rgb * mine.rgb * 1.75, mine.a * 0.6);
		base.rgb = mix(base.rgb, mine.rgb, clamp(mine.a * (near_realm ? 1.1 : 0.4), 0.0, 0.8));
		// Far out, county lines fade away and realm lines thin, or they would crowd into a mesh.
		float close_up = smoothstep(0.35, 1.1, per_texel);
		if (realm) {
			float thick = mix(0.9, 2.8, close_up);
			base.rgb = mix(base.rgb, vec3(0.10, 0.07, 0.04), (1.0 - smoothstep(thick * 0.55, thick, edge)) * mix(0.6, 1.0, close_up));
		} else if (county) {
			base.rgb = mix(base.rgb, vec3(0.13, 0.09, 0.05), 0.42 * close_up * (1.0 - smoothstep(0.3, 1.2, edge)));
		}
		if (id == selected) {
			float rim = county ? 1.0 - smoothstep(1.5, 3.0, edge) : 0.0;
			float beat = 0.5 + 0.5 * sin(TIME * 3.6);
			base.rgb = mix(base.rgb, vec3(1.0, 0.9, 0.55), max(rim, 0.12 + 0.18 * beat));
		}
	}
	else {
		// Slow light moving on the water.
		float wave = sin(t.x * 0.55 + TIME * 1.3 + sin(t.y * 0.21)) * sin(t.y * 0.75 - TIME * 0.9);
		base.rgb += wave * 0.022;
	}
	COLOR = base;
}
