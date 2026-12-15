uniform sampler2D facade : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2DArray facade_layers_0 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray facade_layers_1 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray facade_layers_2 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray facade_layers_3 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray facade_layers_4 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray facade_layers_5 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray facade_layers_6 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray facade_layers_7 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray facade_layers_8 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
global uniform float city_night_mix;
uniform float venue_contrast = 1.0;
#ifdef CITY_CUTAWAY
uniform sampler2D venue_mask : filter_nearest, repeat_disable, hint_default_black;
uniform vec4 venue_mask_rect = vec4(0.0);

bool covers_venue(vec2 pixel) {
	vec2 local = pixel - venue_mask_rect.xy;
	if (any(lessThan(local, vec2(0.0))) || any(greaterThanEqual(local, venue_mask_rect.zw))) {
		return false;
	}
	return textureLod(venue_mask, local / venue_mask_rect.zw, 0.0).a > 0.5;
}
#endif
uniform bool surface_tags = false;
uniform bool luminous = false;
uniform bool window_glass = false;
uniform bool sector_cutaway = false;
uniform int sector_hidden[8];
varying flat vec2 facade_tag;

void vertex() {
	int tag = int(UV2.y);
	facade_tag = vec2(UV2.x, float(tag % 4));
	if (sector_cutaway) {
		int member = tag / 4 - 1;
		if (member >= 0 && (sector_hidden[member / 32] & (1 << (member % 32))) != 0) {
			// The separate cutaway instance draws these triangles in both
			// passes. Degenerate triangles in the batch write no pixels.
			VERTEX = vec3(0.0);
		}
	}
}

// Reflectance of the night materials. Source-color uniforms work in both the
// Compatibility renderer's sRGB space and the linear lighting renderers.
uniform vec4 sky_fill : source_color = vec4(0.62, 0.84, 1.0, 1.0);
uniform vec4 navy : source_color = vec4(0.31, 0.55, 1.0, 1.0);
uniform vec4 violet : source_color = vec4(0.65, 0.39, 0.97, 1.0);
uniform vec4 harbor : source_color = vec4(0.23, 0.72, 0.98, 1.0);
uniform vec4 ice : source_color = vec4(0.24, 0.88, 1.0, 1.0);
uniform vec4 orchid : source_color = vec4(0.96, 0.42, 0.93, 1.0);

vec3 sample_facade(vec2 uv, vec2 dx, vec2 dy, float tag) {
	if (!surface_tags) {
		return textureGrad(facade, uv, dx, dy).rgb;
	}
	if (tag < -0.5) {
		return vec3(1.0);
	}
	int index = int(tag + 0.5);
	vec3 tile = vec3(uv, float(index % 16));
	switch (index / 16) {
		case 0: return textureGrad(facade_layers_0, tile, dx, dy).rgb;
		case 1: return textureGrad(facade_layers_1, tile, dx, dy).rgb;
		case 2: return textureGrad(facade_layers_2, tile, dx, dy).rgb;
		case 3: return textureGrad(facade_layers_3, tile, dx, dy).rgb;
		case 4: return textureGrad(facade_layers_4, tile, dx, dy).rgb;
		case 5: return textureGrad(facade_layers_5, tile, dx, dy).rgb;
		case 6: return textureGrad(facade_layers_6, tile, dx, dy).rgb;
		case 7: return textureGrad(facade_layers_7, tile, dx, dy).rgb;
		case 8: return textureGrad(facade_layers_8, tile, dx, dy).rgb;
	}
	return vec3(1.0);
}

void fragment() {
	// UV2 selects the original surface within one draw. Derivatives are taken
	// before branching so adjacent faces retain their original mip selection.
	vec2 dx = dFdx(UV), dy = dFdy(UV);
#ifdef CITY_CUTAWAY
	// Complementary passes keep unmasked pixels in the opaque depth pass.
	// Depth testing leaves anything behind the selected venue hidden.
	bool covered = covers_venue(FRAGCOORD.xy);
	#ifdef CITY_FADED
		if (!covered) { discard; }
	#else
		if (covered) { discard; }
	#endif
#endif
	vec2 tag = surface_tags ? facade_tag : vec2(0.0);
	vec3 texel = sample_facade(UV, dx, dy, tag.x);
	bool glass = window_glass || tag.y > 1.5;
	vec3 ink = texel * COLOR.rgb * venue_contrast;
	const vec3 luma = vec3(0.2126, 0.7152, 0.0722);
	ROUGHNESS = 1.0;
	if (luminous || (tag.y > 0.5 && tag.y < 1.5)) {
		// Signs, holograms and neon tubing retain their authored hues. Keep the
		// dark fields of a billboard dark so its lettering reads at a distance.
		float value = dot(ink, luma);
		vec3 sign_color = mix(vec3(value), ink, 1.0 + 0.22 * city_night_mix);
		ALBEDO = vec3(0.0);
		EMISSION = max(sign_color, vec3(0.0)) * (1.0 + 0.26 * city_night_mix);
	} else {
		float value = dot(ink, luma);
		vec3 day = vec3(0.0);
		vec3 night = vec3(0.0);
		// The night blend is uniform across the viewport. At either extreme,
		// each pixel only needs the palette that contributes to its color.
		if (city_night_mix < 1.0) {
			float shade = OUTPUT_IS_SRGB ? 1.0 - smoothstep(0.18, 0.68, value) : 1.0 - smoothstep(0.025, 0.42, value);
			day = mix(ink, value * sky_fill.rgb, 0.18 + 0.32 * shade);
			if (glass) {
				day = mix(day, value * sky_fill.rgb, 0.28);
			}
		}
		if (city_night_mix > 0.0) {
			float peak = max(max(ink.r, ink.g), max(ink.b, 0.001));
			float warmth = (ink.r - ink.b) / peak;
			float green = (ink.g - ink.r) / peak;
			vec3 tint = mix(navy.rgb, violet.rgb, smoothstep(-0.28, 0.52, warmth));
			tint = mix(tint, harbor.rgb, 0.80 * smoothstep(0.10, 0.52, green));
			night = mix(ink, value * tint, 0.91);

			// Only the lit panes on the three glass atlases catch this extra light.
			if (glass) {
				float pane = OUTPUT_IS_SRGB ? smoothstep(0.37, 0.82, value) : smoothstep(0.11, 0.64, value);
				vec3 window_color = mix(ice.rgb, orchid.rgb, smoothstep(-0.12, 0.48, warmth));
				EMISSION = window_color * pane * city_night_mix * 0.36;
			}
		}
		ALBEDO = mix(day, night, city_night_mix);
	}
#ifdef CITY_FADED
	ALPHA = 0.10;
#endif
}
