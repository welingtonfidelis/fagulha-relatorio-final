shader_type spatial;
// A rocha das jazidas (doc §32): a pedra escura com a cor dos vértices, a poeira do planeta assentada em cima e os
// veios de metal, que brilham enquanto a jazida tem o que dar (`veios`, de 1 a 0).
render_mode diffuse_burley;

uniform vec4 brilho : source_color = vec4(0.3, 0.65, 1.0, 1.0);
uniform float veios = 1.0;
uniform vec4 poeira : source_color = vec4(0.5, 0.38, 0.3, 1.0);
uniform sampler2D ruido : hint_default_white, filter_linear_mipmap, repeat_enable;

varying vec3 pm;
varying vec3 nm;

void vertex() {
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 an = abs(nm);
	vec2 uv = an.y > max(an.x, an.z) ? pm.xz : (an.x > an.z ? pm.zy : pm.xy);
	float n = texture(ruido, uv * 0.45).r;
	float n2 = texture(ruido, uv * 1.6 + vec2(0.5, 0.2)).r;
	// a cor dos vértices vem como na tela. Presa entre 0 e 1: com MSAA, num triângulo fino a cor é lida fora dele e
	// pode sair negativa; pow de negativo dá NaN, e o glow espalha o pixel NaN numa bola branca (doc §40.1)
	vec3 c = pow(clamp(COLOR.rgb, 0.0, 1.0), vec3(2.2)) * (0.75 + 0.4 * n2);
	c = mix(c, poeira.rgb * 0.9, smoothstep(0.55, 0.95, nm.y) * smoothstep(0.35, 0.65, n2) * 0.7);
	// os veios: onde o ruído cruza o meio, só em algumas zonas da pedra
	float zona = smoothstep(0.48, 0.66, texture(ruido, uv * 0.16 + vec2(0.31, 0.77)).r);
	float v = (1.0 - smoothstep(0.0, 0.025, abs(n - 0.5))) * smoothstep(0.3, 0.6, n2) * zona;
	c = mix(c, vec3(0.22, 0.3, 0.38), v * 0.85);
	ALBEDO = c;
	ROUGHNESS = 0.88 - v * 0.6;
	METALLIC = v * 0.6;
	EMISSION = brilho.rgb * v * veios * 1.6;
}
