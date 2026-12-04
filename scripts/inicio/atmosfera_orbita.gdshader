// O halo do ar em volta do planeta: uma casca maior, somada à tela, forte na borda e do lado do sol.
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_back;

uniform vec3 cor : source_color = vec3(0.5, 0.7, 1.0);
uniform vec3 sol_dir = vec3(1.0, 0.0, 0.0); // para onde está o sol, no mundo
uniform float forca = 1.4;

varying vec3 v_normal_mundo;

void vertex() {
	v_normal_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float borda = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float halo = pow(borda, 3.0);
	// o lado da noite quase não brilha; o crepúsculo puxa para o quente
	float luz = dot(v_normal_mundo, normalize(sol_dir));
	float dia = smoothstep(-0.35, 0.4, luz);
	vec3 c = mix(cor * vec3(1.2, 0.7, 0.5), cor, smoothstep(-0.1, 0.5, luz));
	// a casca é maior que o planeta: no meio dela, só um véu
	ALBEDO = c * (halo * 2.2 + 0.06) * dia * forca;
}
