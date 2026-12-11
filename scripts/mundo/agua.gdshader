// A água dos lagos (doc §30): clara na beira e funda no meio (pela profundidade da tela), com marolas que andam
// e, na chuva, anéis de gotas.
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back;

uniform vec3 cor_raso : source_color = vec3(0.2, 0.35, 0.32);
uniform vec3 cor_fundo : source_color = vec3(0.03, 0.08, 0.09);
uniform float chuva = 0.0;
uniform sampler2D tela_prof : hint_depth_texture, filter_nearest;

varying vec3 v_mundo;

#include "res://scripts/mundo/agua_ondas.gdshaderinc"
#include "res://scripts/mundo/fendas.gdshaderinc"

void vertex() {
	v_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (na_fenda(v_mundo.xz)) {
		discard;
	}
	float prof = texture(tela_prof, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, prof, 1.0);
	v.xyz /= v.w;
	float espessura = clamp(-v.z + VERTEX.z, 0.0, 60.0);
	float t = 1.0 - exp(-espessura * 0.55);
	vec2 p = v_mundo.xz;
	float e = 0.15;
	float h0 = ondas(p);
	vec2 grad = vec2(ondas(p + vec2(e, 0.0)) - h0, ondas(p + vec2(0.0, e)) - h0) / e;
	if (chuva > 0.0) {
		vec2 q = p * 1.6;
		float a0 = aneis(q);
		grad += vec2(aneis(q + vec2(0.05, 0.0)) - a0, aneis(q + vec2(0.0, 0.05)) - a0) * 8.0 * chuva;
	}
	vec3 n_mundo = normalize(vec3(-grad.x * 0.35, 1.0, -grad.y * 0.35));
	NORMAL = normalize((VIEW_MATRIX * vec4(n_mundo, 0.0)).xyz);
	ALBEDO = mix(cor_raso, cor_fundo, t);
	ALPHA = mix(0.35, 0.93, smoothstep(0.0, 0.8, t));
	ROUGHNESS = 0.06;
	METALLIC = 0.0;
	SPECULAR = 0.55;
	// espuma fina onde a água encosta no chão
	float espuma = smoothstep(0.25, 0.0, espessura) * (0.5 + 0.5 * agua_ruido(p * 3.0 + TIME * 0.3));
	ALBEDO = mix(ALBEDO, vec3(0.75, 0.8, 0.78), espuma * 0.6);
}
