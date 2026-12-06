shader_type spatial;
// O farol de um lugar de pesquisa não lido (doc §51): uma faixa de luz que sobe do lugar, sempre virada para a
// câmera, com pulsos subindo. De longe ela não fica mais fina que uns pixels (a largura cresce com a distância) e a
// névoa não a apaga: dá para achar o lugar de qualquer canto do mapa. Perto do robô ela some (`forca`).
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, world_vertex_coords;

uniform vec4 cor : source_color = vec4(0.42, 0.88, 1.0, 1.0);
uniform float largura = 0.9; // m, de perto (era 1,4: doc §106)
uniform float pixel = 0.003; // a largura mínima, em fração da distância (uns 3 px numa tela de 1080)
uniform float intensidade = 1.0;
instance uniform float forca = 1.0;
instance uniform float altura = 120.0;
instance uniform float fase = 0.0;

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	vec3 para = CAMERA_POSITION_WORLD - base;
	para.y = 0.0;
	float d = max(length(para), 0.01);
	vec3 lado = vec3(-para.z, 0.0, para.x) / d;
	float w = max(largura, d * pixel);
	VERTEX = base + lado * (UV.x - 0.5) * w + vec3(0.0, UV.y * altura, 0.0);
}

void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	float nucleo = exp(-x * x * 22.0);
	float halo = exp(-x * x * 3.5) * 0.3;
	float y = UV.y;
	float some = 1.0 - smoothstep(0.0, 1.0, y);
	some *= some;
	float pe = smoothstep(0.0, 0.015, y);
	// os pulsos que sobem
	float onda = fract(y * altura / 22.0 - TIME * 0.5 + fase);
	float pulso = smoothstep(0.0, 0.08, onda) * (1.0 - smoothstep(0.08, 0.3, onda));
	float a = (nucleo + halo) * some * pe * (0.5 + 1.1 * pulso);
	ALBEDO = cor.rgb * intensidade;
	ALPHA = clamp(a * forca, 0.0, 1.0);
}
