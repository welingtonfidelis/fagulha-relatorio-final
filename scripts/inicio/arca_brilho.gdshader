shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// O motor da Arca em cruzeiro (relatório §286): sem chama, só o brilho dentro do bocal, forte na garganta e sumindo
// até a boca, respirando devagar. `garganta` e `boca` são o Z do nó `chama`. Com `halo`, o mesmo brilho num quadro
// virado para a câmera na boca do bocal (o que se vê de lado).

uniform vec4 cor : source_color = vec4(0.55, 0.8, 1.0, 1.0);
uniform float forca = 0.85;
uniform float garganta = -3.7;
uniform float boca = 5.4;
uniform float respira = 0.18;  // o quanto o brilho sobe e desce
uniform float periodo = 5.0;  // s
uniform bool halo = false;

varying float z_local;

void vertex() {
	z_local = VERTEX.z;
	if (halo) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	}
}

void fragment() {
	float k;
	if (halo) {
		float d = length(UV - 0.5) * 2.0;
		k = pow(max(1.0 - d, 0.0), 2.6);
	} else {
		float t = clamp((z_local - garganta) / (boca - garganta), 0.0, 1.0);
		k = pow(1.0 - t, 2.4);
	}
	float vai = 1.0 - respira * 0.5 + respira * 0.5 * sin(TIME * TAU / periodo);
	ALBEDO = cor.rgb * forca * k * vai;
}
