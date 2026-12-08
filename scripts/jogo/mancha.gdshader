// As manchas de gosma e as marcas de bala (doc §49): um quadro deitado por instância de um MultiMesh. A folha
// tem quatro desenhos (2×2); INSTANCE_CUSTOM.x escolhe qual. A cor da instância tinge (o alfa dela apaga) e a
// gosma molhada brilha mais que a marca seca.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;

uniform sampler2D folha : source_color, filter_linear_mipmap, repeat_disable;
uniform float aspero = 0.35;
uniform float especular = 0.5;

varying float v_cel;

// O quadro é puxado `puxa` m na direção da câmera (P6): o chão desenhado (o Terrain3D, com o relevo fino) fica
// alguns centímetros acima do chão da colisão e da grade de alturas, e as marcas das balas sumiam embaixo dele.
uniform float puxa = 0.18;

void vertex() {
	v_cel = INSTANCE_CUSTOM.x;
	vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v += normalize(-v) * min(puxa, length(v) * 0.5);
	POSITION = PROJECTION_MATRIX * vec4(v, 1.0);
}

void fragment() {
	float k = floor(v_cel + 0.5);
	vec2 cel = vec2(mod(k, 2.0), floor(k / 2.0));
	vec4 t = texture(folha, (clamp(UV, vec2(0.002), vec2(0.998)) + cel) * 0.5);
	ALBEDO = COLOR.rgb * t.rgb;
	ALPHA = t.a * COLOR.a;
	ROUGHNESS = aspero;
	SPECULAR = especular;
}
