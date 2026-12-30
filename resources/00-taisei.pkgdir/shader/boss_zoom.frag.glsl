#version 330 core

#include "lib/render_context.glslh"
#include "lib/util.glslh"
#include "interface/standard.glslh"

UNIFORM(1) vec2 blur_orig; // center
UNIFORM(2) vec2 fix_orig;
UNIFORM(3) float blur_rad;  // radius of zoom effect
UNIFORM(4) float rad;
UNIFORM(5) float ratio; // texture h/w
UNIFORM(6) vec4 color;

vec2 distort(vec2 p, float f) {
	return mix(p * f * rot(tau * f), p, f);
}

vec3 sampleZoom(vec3 ca) {
	vec2 pos = texCoordRaw - blur_orig;
	vec2 posProportional = pos * vec2(1, ratio);

	vec3 z = ca * vec3(length(posProportional) / blur_rad);
	vec3 result;

	const float threshold = 0.94;

	if(all(greaterThan(z, vec3(threshold)))) {
		result = texture(tex, texCoordRaw).rgb;
	} else {
		z = 4 * z * z * z;
		// tanh(z) for z >= 0, written so it can't overflow into NaN
		// (exp(2z) does on some compilers once z gets large).
		vec3 e = exp(-2.0 * min(z, vec3(16.0)));
		z = (1.0 - e) / (1.0 + e);
		z = sqrt(max(z, vec3(0.0)));

		vec2 posR = distort(pos, z.r) + blur_orig;
		vec2 posG = distort(pos, z.g) + blur_orig;
		vec2 posB = distort(pos, z.b) + blur_orig;

		result = vec3(
			texture(tex, posR).r,
			texture(tex, posG).g,
			texture(tex, posB).b
		);
	}

	#if 0
	if(result == texture(tex, texCoordRaw).rgb) {
		result = vec3(1);
	}
	#endif

	return result;
}

vec3 getCA(float f) {
	return (1.0 + f * vec3(1, 2, 3));
}

void main(void) {
	fragColor.rgb = sampleZoom(getCA(0.035));
	fragColor.a = 1.0;

	vec2 pos = (texCoordRaw - fix_orig) * vec2(1, ratio);
	// pow() with a zero exponent or base is undefined in GLSL; keep both
	// strictly positive so every GPU computes the same darkening.
	vec4 e = vec4(3.0 * max(0.0, rad - length(pos)));
	fragColor *= exp2(e * log2(max(color, vec4(1.0 / 1024.0))));
}
