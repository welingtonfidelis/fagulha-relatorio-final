shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// A pintura gasta do robô RECON-01 (doc §136), do rascunho dele: a chapa branca com a poeira laranja em manchas, mais
// grossa embaixo (pés e canelas), e riscos finos. Tudo no espaço do robô parado, que o modelo guarda nas UVs
// (`tools/robo_recon.py`: UV = (x, y), UV2 = (z, 0)), então a poeira não escorrega quando a junta gira.

uniform vec4 cor : source_color = vec4(0.86, 0.83, 0.76, 1.0);
uniform float metal : hint_range(0.0, 1.0) = 0.1;
uniform float aspero : hint_range(0.0, 1.0) = 0.55;
uniform float sujeira : hint_range(0.0, 2.0) = 1.0; // quanto a poeira pega nesta cor (o escuro, menos)
uniform float riscos : hint_range(0.0, 1.0) = 1.0;
uniform vec4 poeira : source_color = vec4(0.8, 0.46, 0.2, 1.0);
uniform sampler2D ruido : hint_default_white, filter_linear_mipmap, repeat_enable;

varying vec3 pm;
varying vec3 nm;

void vertex() {
	pm = vec3(UV.x, UV.y, UV2.x);
	nm = NORMAL;
}

// o ruído projetado pelos três eixos, pesando pela direção da face
float tri(vec3 p, vec3 n, float esc) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= max(w.x + w.y + w.z, 0.0001);
	return texture(ruido, p.zy * esc).r * w.x + texture(ruido, p.xz * esc).r * w.y + texture(ruido, p.xy * esc).r * w.z;
}

void fragment() {
	vec3 c = cor.rgb;
	float r = aspero;
	float m = metal;
	vec3 an = abs(nm);
	float n1 = tri(pm, nm, 3.2); // as manchas (uns 10 cm)
	float n2 = tri(pm + vec3(3.1, 1.7, 5.3), nm, 11.0); // o pontilhado
	// a poeira: uma camada que sobe do chão até as canelas, manchas soltas e as quinas (as faces do chanfro, que
	// não olham reto para nenhum eixo) gastas e empoeiradas, como as bordas das placas no rascunho
	float baixo = 1.0 - smoothstep(0.02, 0.3, pm.y + (n1 - 0.5) * 0.16);
	float mancha = smoothstep(0.72, 0.86, n1 * 0.72 + n2 * 0.42);
	float quina = 1.0 - smoothstep(0.93, 0.985, max(an.x, max(an.y, an.z)));
	float borda = quina * smoothstep(0.45, 0.7, n1 * 0.55 + n2 * 0.6);
	float p = clamp((baixo * (0.35 + 0.5 * n2) + mancha * (0.5 + 0.5 * n2) + borda * 0.75) * sujeira, 0.0, 1.0);
	c = mix(c, poeira.rgb * (0.78 + 0.35 * n2), p * 0.72);
	r = mix(r, 0.92, p);
	m = mix(m, 0.0, p);
	// os riscos: as curvas de nível de um ruído esticado, só em algumas partes (finos, claros por cima do escuro e
	// escuros por cima do claro)
	vec2 uvr = an.x > max(an.y, an.z) ? pm.zy : (an.y > an.z ? pm.xz : pm.xy);
	float sr = texture(ruido, uvr * vec2(26.0, 3.0) + vec2(0.31, 0.77)).r;
	float linha = 1.0 - smoothstep(0.0, 0.012, abs(sr - 0.5));
	float onde = smoothstep(0.55, 0.7, texture(ruido, uvr * 1.7 + vec2(0.6, 0.2)).r);
	float risco = linha * onde * riscos;
	float claro = step(0.4, dot(cor.rgb, vec3(0.33)));
	c = mix(c, mix(c * 1.7 + 0.08, c * 0.45, claro), risco * 0.6);
	ALBEDO = c;
	ROUGHNESS = r;
	METALLIC = m;
}
