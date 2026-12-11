// O furo das fendas das fissuras (relatório §251) nos planos que passam por baixo do chão: o gelo e a água dos lagos
// (do tamanho do mapa, abaixo do relevo). Na boca da fenda o Terrain3D está furado, e eles tampavam a fenda. (Os
// véus do vento passam por cima da boca: cortados na caixa, faziam recortes retos no chão.) A caixa da boca, no espaço da fenda (x ao longo), girada pelo ângulo dela:
// `Mundo.fendas_shader`.
uniform vec4 fendas[8]; // x, z, cos, sin
uniform int n_fendas = 0;

bool na_fenda(vec2 p) {
	for (int i = 0; i < n_fendas; i++) {
		vec2 d = p - fendas[i].xy;
		if (dot(d, d) > 121.0) {
			continue;
		}
		float lx = d.x * fendas[i].z - d.y * fendas[i].w;
		float lz = d.x * fendas[i].w + d.y * fendas[i].z;
		if (lx > -9.6 && lx < 10.1 && abs(lz) < 3.6) {
			return true;
		}
	}
	return false;
}
