// O enxame (doc §20). Portado da ideia do Outpost 7 (posto-avancado/src/sim/swarm.ts): campo de fluxo até os
// alvos, hash espacial para separar os vizinhos, fila de saída e carcaças. Aqui o robô e os coletores também
// são presas, os muros e prédios têm vida e são mordidos, o saltador gruda e o zumbidor voa (Etapa 1, doc §26).
#include "enxame.h"

#include <godot_cpp/classes/rendering_server.hpp>
#include <godot_cpp/classes/worker_thread_pool.hpp>
#include <godot_cpp/variant/callable_method_pointer.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/core/error_macros.hpp>

#include <algorithm>
#include <chrono>
#include <cmath>
#include <cstring>
#include <functional>
#include <limits>
#include <queue>

using namespace godot;

namespace {

constexpr float PI_F = 3.14159265358979f;
constexpr float SEM_CAMINHO = std::numeric_limits<float>::infinity();
constexpr float ALCANCE_MORDIDA = 0.5f; // folga entre a borda do inseto e a da presa para morder
constexpr float ALVO_PERTO = 3.0f; // a essa distância de um alvo sem estrutura, o inseto para e morde
constexpr float INTERVALO_MORDIDA = 1.0f;
constexpr int VIZINHOS_MAX = 12;

// Muros e prédios (doc §12.2, como no Outpost 7): cada mordida tira vida por segundo; só umas poucas cabem na
// frente de cada célula. No caminho, a célula de estrutura custa mais quanto mais vida tem: o enxame acha o
// ponto fraco sozinho.
constexpr float MORDIDA_ESTR = 4.0f; // vida por segundo de cada mordida, vezes a mordida da espécie
constexpr int VAGAS_MORDIDA = 3;
constexpr float CUSTO_VIDA = 40.0f; // cada 40 de vida custa uma célula a mais de caminho
constexpr float CAMPO_INTERVALO = 3.0f; // com vida mudando, o campo se refaz no máximo a cada tanto

// Saltador (doc §12.1): bote até 6 m, gruda na presa e morde até ser sacudido; pula o muro com a pilha alta.
constexpr float BOTE_ALCANCE = 6.0f;
constexpr float BOTE_TEMPO = 0.45f;
constexpr float BOTE_VEL = 3.0f; // vezes a velocidade dele
constexpr float BOTE_ALTURA = 0.9f;
constexpr float BOTE_ESPERA = 3.0f;
constexpr int PRESOS_MAX = 6; // grudados numa presa ao mesmo tempo
constexpr float INTERVALO_PRESO = 0.7f;
constexpr float SALTO_TEMPO = 0.8f;
constexpr float SALTO_ALTURA = 4.5f;
constexpr int SALTO_PILHA = 5; // quantos empurrando a célula do muro para o saltador pular
constexpr float TEMPO_TONTO = 1.2f;
constexpr float GRAVIDADE = 20.0f;

// Zumbidor: voa a uns 2,4 m, caça a presa até 120 m (quem voa chama mais) e não liga para muro.
constexpr float ALTURA_VOO = 2.4f;
constexpr float VOO_CACA = 120.0f;

constexpr float CUSPE_ALCANCE = 8.0f; // o cuspidor para a esta distância e cospe
constexpr float CUSPE_INTERVALO = 2.4f;
constexpr float CUSPE_DANO = 5.0f; // na presa (no robô, come a blindagem primeiro)
constexpr float CUSPE_DANO_ESTR = 30.0f; // em cada estrutura no respingo
constexpr float CUSPE_G = 14.0f;
constexpr float CUSPE_RESPINGO = 1.4f;
constexpr float RECUO_TEMPO = 40.0f; // recuando, some depois disso mesmo sem chegar

double agora_ms() {
	using namespace std::chrono;
	return duration<double, std::milli>(steady_clock::now().time_since_epoch()).count();
}

float ang_dif(float a, float b) {
	float d = b - a;
	while (d > PI_F) {
		d -= 2.0f * PI_F;
	}
	while (d < -PI_F) {
		d += 2.0f * PI_F;
	}
	return d;
}

// Um inseto no buffer do MultiMesh: girado em Y pelo rumo, com escala, cor e o dado livre do shader.
inline void escrever(float *o, float x, float y, float z, float head, float s, float r, float g, float b, float c0, float c1, float c2, float c3) {
	const float c = std::cos(head) * s;
	const float sn = std::sin(head) * s;
	o[0] = c;
	o[1] = 0.0f;
	o[2] = sn;
	o[3] = x;
	o[4] = 0.0f;
	o[5] = s;
	o[6] = 0.0f;
	o[7] = y;
	o[8] = -sn;
	o[9] = 0.0f;
	o[10] = c;
	o[11] = z;
	o[12] = r;
	o[13] = g;
	o[14] = b;
	o[15] = 1.0f;
	o[16] = c0;
	o[17] = c1;
	o[18] = c2;
	o[19] = c3;
}

} // namespace

Enxame::Enxame() {
	// Doc §12.1, para o robô de 1,2 m. Vida, velocidade e mordida são os multiplicadores do Outpost 7.
	especies_[CORREDOR] = { 1.0f, 6.0f, 0.3f, 0.5f, 1.0f, false, false }; // 0,6 m: a massa
	especies_[SALTADOR] = { 0.6f, 7.8f, 0.32f, 0.58f, 0.8f, false, true }; // 0,7 m: bote, gruda, pula muro
	especies_[ZUMBIDOR] = { 0.3f, 9.6f, 0.15f, 0.21f, 0.3f, true, false }; // 0,25 m: voa
	// Estágio 2. O couraçado (1,6 m): blindado na frente, fraco atrás, abre brecha no muro. O cuspidor (1,2 m):
	// para a 8 m e cospe ácido na presa ou no muro.
	especies_[COURACADO] = { 3.0f, 3.3f, 0.7f, 1.35f, 2.0f, false, false };
	especies_[COURACADO].frente = 0.25f;
	especies_[COURACADO].costas = 1.5f;
	especies_[COURACADO].estr = 3.0f;
	especies_[COURACADO].biomassa = 3.0f;
	especies_[CUSPIDOR] = { 1.3f, 4.5f, 0.5f, 1.0f, 0.6f, false, false };
	especies_[CUSPIDOR].cospe = true;
	especies_[CUSPIDOR].biomassa = 2.0f;
	for (int e = 5; e < ESPECIES; e++) {
		especies_[e] = especies_[CORREDOR];
	}
}

// ------------------------------------------------------------------ montagem

void Enxame::configurar(int max_insetos, int max_perto, int max_carcacas) {
	max_ = std::max(1, max_insetos);
	cap_perto_ = std::clamp(max_perto, 0, max_);
	cap_carc_ = std::max(0, max_carcacas);
	for (auto *v : { &px_, &py_, &pz_, &ox_, &oy_, &oz_, &vx_, &vy_, &vz_, &head_, &ohead_, &fase_, &ofase_, &vida_, &golpe_, &mord_, &tom_, &esc_, &t_est_, &espera_, &offx_, &offy_, &offz_ }) {
		v->assign(max_, 0.0f);
	}
	for (auto *v : { &esp_, &vivo_, &est_, &presa_ }) {
		v->assign(max_, 0);
	}
	mord_cel_.assign(max_, -1);
	hord_.assign(max_, 0);
	hcel_.assign(max_, 0);
	carc_.assign(cap_carc_, Carcaca{ 0, 0, 0, 0, 0, 0, 1e9f, 0 });
	n_ = vivos_ = 0;
	carc_prox_ = carc_ativas_ = 0;
	grupos_.clear();
}

void Enxame::definir_chao(float origem_x, float origem_z, float passo, int nx, int nz, const PackedFloat32Array &alturas) {
	ERR_FAIL_COND_MSG(nx <= 1 || nz <= 1 || passo <= 0.0f, "Enxame: grade do chão inválida");
	ERR_FAIL_COND_MSG(alturas.size() != nx * nz, "Enxame: alturas precisam ter nx * nz valores");
	gx0_ = origem_x;
	gz0_ = origem_z;
	gp_ = passo;
	gnx_ = nx;
	gnz_ = nz;
	alt_.assign(alturas.ptr(), alturas.ptr() + alturas.size());
	bloq_.assign(nx * nz, 0);
	dist_.assign(nx * nz, SEM_CAMINHO);
	fdx_.assign(nx * nz, 0.0f);
	fdz_.assign(nx * nz, 0.0f);
	estr_.assign(nx * nz, -1);
	mtick_.assign(nx * nz, -1);
	mn_.assign(nx * nz, 0);
	pn_.assign(nx * nz, 0);
	estruturas_.clear();
	caidas_.clear();
	hnx_ = int(std::ceil(nx * passo / hp_)) + 1;
	hnz_ = int(std::ceil(nz * passo / hp_)) + 1;
	hini_.assign(hnx_ * hnz_ + 1, 0);
	campo_sujo_ = true;
}

void Enxame::bloquear(float x0, float z0, float x1, float z1, bool sim) {
	if (gnx_ == 0) {
		return;
	}
	const int i0 = std::clamp(int(std::floor((std::min(x0, x1) - gx0_) / gp_)), 0, gnx_ - 1);
	const int i1 = std::clamp(int(std::floor((std::max(x0, x1) - gx0_) / gp_)), 0, gnx_ - 1);
	const int j0 = std::clamp(int(std::floor((std::min(z0, z1) - gz0_) / gp_)), 0, gnz_ - 1);
	const int j1 = std::clamp(int(std::floor((std::max(z0, z1) - gz0_) / gp_)), 0, gnz_ - 1);
	for (int j = j0; j <= j1; j++) {
		for (int i = i0; i <= i1; i++) {
			bloq_[j * gnx_ + i] = sim ? 1 : 0;
		}
	}
	campo_sujo_ = true;
}

void Enxame::definir_alvos(const PackedVector3Array &pontos) {
	alvos_.assign(pontos.ptr(), pontos.ptr() + pontos.size());
	campo_sujo_ = true;
}

void Enxame::definir_especie(int esp, float vida, float velocidade, float raio, float escala, float mordida) {
	ERR_FAIL_INDEX(esp, ESPECIES);
	Especie &s = especies_[esp];
	s.vida = vida;
	s.vel = velocidade;
	s.raio = raio;
	s.escala = escala;
	s.mordida = mordida;
}

void Enxame::definir_robo(const Vector3 &pos, bool no_ar) {
	presas_[0] = { pos, robo_raio_, no_ar };
	n_presas_ = std::max(n_presas_, 1);
}

void Enxame::definir_raio_robo(float raio) {
	robo_raio_ = std::max(0.05f, raio);
	presas_[0].raio = robo_raio_;
}

void Enxame::definir_perseguicao(float raio) {
	persegue_ = std::max(0.0f, raio);
}

// Todas as presas de uma vez (a 0 é o robô). Chamado a cada quadro: quem está grudado é desenhado em cima da
// posição daqui, sem atraso.
void Enxame::definir_presas(const PackedVector3Array &posicoes, const PackedFloat32Array &raios, const PackedByteArray &no_ar) {
	const int n = std::min(int(posicoes.size()), PRESAS_MAX);
	for (int k = 0; k < n; k++) {
		presas_[k].pos = posicoes[k];
		presas_[k].raio = k < raios.size() ? raios[k] : 0.45f;
		presas_[k].ar = k < no_ar.size() && no_ar[k] != 0;
	}
	n_presas_ = n;
}

// ------------------------------------------------------------------ estruturas

// Um retângulo de células com vida: muro, portão, prédio ou o módulo. Devolve o id (nunca reaproveitado).
int Enxame::estrutura(float x0, float z0, float x1, float z1, float vida, int tipo) {
	ERR_FAIL_COND_V_MSG(gnx_ == 0, -1, "Enxame: defina o chão antes das estruturas");
	Estrutura s;
	s.i0 = std::clamp(int(std::floor((std::min(x0, x1) - gx0_) / gp_)), 0, gnx_ - 1);
	s.i1 = std::clamp(int(std::ceil((std::max(x0, x1) - gx0_) / gp_)) - 1, 0, gnx_ - 1);
	s.j0 = std::clamp(int(std::floor((std::min(z0, z1) - gz0_) / gp_)), 0, gnz_ - 1);
	s.j1 = std::clamp(int(std::ceil((std::max(z0, z1) - gz0_) / gp_)) - 1, 0, gnz_ - 1);
	s.i1 = std::max(s.i1, s.i0);
	s.j1 = std::max(s.j1, s.j0);
	s.vida = s.vida_max = std::max(1.0f, vida);
	s.tipo = tipo;
	s.viva = true;
	const int id = int(estruturas_.size());
	estruturas_.push_back(s);
	for (int j = s.j0; j <= s.j1; j++) {
		for (int i = s.i0; i <= s.i1; i++) {
			estr_[j * gnx_ + i] = id;
		}
	}
	campo_sujo_ = true;
	return id;
}

void Enxame::remover_estrutura(int id) {
	if (id < 0 || id >= int(estruturas_.size()) || !estruturas_[id].viva) {
		return;
	}
	Estrutura &s = estruturas_[id];
	for (int j = s.j0; j <= s.j1; j++) {
		for (int i = s.i0; i <= s.i1; i++) {
			if (estr_[j * gnx_ + i] == id) {
				estr_[j * gnx_ + i] = -1;
			}
		}
	}
	s.viva = false;
	s.vida = 0.0f;
	campo_sujo_ = true;
}

void Enxame::derrubar(int e) {
	remover_estrutura(e);
	caidas_.push_back(e);
}

float Enxame::vida_estrutura(int id) const {
	if (id < 0 || id >= int(estruturas_.size()) || !estruturas_[id].viva) {
		return 0.0f;
	}
	return estruturas_[id].vida;
}

void Enxame::definir_vida_estrutura(int id, float vida) {
	if (id < 0 || id >= int(estruturas_.size()) || !estruturas_[id].viva) {
		return;
	}
	Estrutura &s = estruturas_[id];
	s.vida = std::clamp(vida, 0.01f, s.vida_max);
	vida_mudou_ = true;
}

PackedInt32Array Enxame::estruturas_caidas() {
	PackedInt32Array r;
	for (int e : caidas_) {
		r.push_back(e);
	}
	caidas_.clear();
	return r;
}

// Quem empurra uma célula de estrutura a morde, até VAGAS_MORDIDA por célula; os de trás só empurram (e
// contam para a pilha do saltador). Roda fora das threads, depois do movimento.
void Enxame::morder_estruturas(float dt) {
	for (int i = 0; i < n_; i++) {
		const int c = mord_cel_[i];
		if (c < 0 || !vivo_[i]) {
			continue;
		}
		const int e = estr_[c];
		if (e < 0) {
			continue; // caiu neste tick
		}
		if (mtick_[c] != tick_) {
			mtick_[c] = tick_;
			mn_[c] = 0;
			pn_[c] = 0;
		}
		if (pn_[c] < 65535) {
			pn_[c]++;
		}
		if (mn_[c] >= VAGAS_MORDIDA) {
			continue;
		}
		mn_[c]++;
		Estrutura &s = estruturas_[e];
		s.vida -= especies_[esp_[i]].mordida * especies_[esp_[i]].estr * MORDIDA_ESTR * dt;
		vida_mudou_ = true;
		if (s.vida <= 0.0f) {
			derrubar(e);
		}
	}
}

// ------------------------------------------------------------------ horda

void Enxame::soltar(int quantidade, const Vector3 &centro, float raio, int especie) {
	if (quantidade <= 0) {
		return;
	}
	fila_.push_back({ quantidade, centro, raio, std::clamp(especie, 0, ESPECIES - 1) });
}

void Enxame::limpar() {
	n_ = vivos_ = 0;
	fila_.clear();
	carc_prox_ = carc_ativas_ = 0;
	for (auto &c : carc_) {
		c.idade = 1e9f;
	}
	for (int p = 0; p < PRESAS_MAX; p++) {
		dano_presa_[p] = 0.0f;
		acido_presa_[p] = 0.0f;
		presos_n_[p] = 0;
	}
	cuspes_.clear();
	respingos_.clear();
	dano_alvo_ = 0.0f;
	saltos_muro_ = 0;
}

// A horda desiste: quem está vivo larga tudo e volta para `ponto`, onde some (sem carcaça). A fila que ainda
// não saiu é cancelada.
void Enxame::recuar(const Vector3 &ponto) {
	recua_ = ponto;
	fila_.clear();
	for (int i = 0; i < n_; i++) {
		if (!vivo_[i]) {
			continue;
		}
		if (!especies_[esp_[i]].voa) {
			py_[i] = altura(px_[i], pz_[i]); // quem estava grudado ou no meio do salto cai no chão
		}
		est_[i] = RECUA;
		t_est_[i] = 0.0f;
	}
}

int Enxame::na_fila() const {
	int t = 0;
	for (const auto &o : fila_) {
		t += o.resta;
	}
	return t;
}

int Enxame::vivos_especie(int esp) const {
	int t = 0;
	for (int i = 0; i < n_; i++) {
		if (vivo_[i] && esp_[i] == esp) {
			t++;
		}
	}
	return t;
}

// ------------------------------------------------------------------ ajudantes

float Enxame::sorte() {
	uint32_t x = rng_;
	x ^= x << 13;
	x ^= x >> 17;
	x ^= x << 5;
	rng_ = x;
	return float(x >> 8) * (1.0f / 16777216.0f);
}

int Enxame::celula(float x, float z) const {
	const int i = int(std::floor((x - gx0_) / gp_));
	const int j = int(std::floor((z - gz0_) / gp_));
	if (i < 0 || j < 0 || i >= gnx_ || j >= gnz_) {
		return -1;
	}
	return j * gnx_ + i;
}

bool Enxame::bloqueado(float x, float z) const {
	const int c = celula(x, z);
	return c < 0 || bloq_[c] != 0 || estr_[c] >= 0;
}

int Enxame::estrutura_em(float x, float z) const {
	const int c = celula(x, z);
	return (c >= 0 && estr_[c] >= 0) ? c : -1;
}

float Enxame::altura(float x, float z) const {
	if (gnx_ == 0) {
		return 0.0f;
	}
	// As alturas ficam no centro de cada célula; entre elas, bilinear.
	const float fx = std::clamp((x - gx0_) / gp_ - 0.5f, 0.0f, float(gnx_ - 1));
	const float fz = std::clamp((z - gz0_) / gp_ - 0.5f, 0.0f, float(gnz_ - 1));
	const int i = std::min(int(fx), gnx_ - 2);
	const int j = std::min(int(fz), gnz_ - 2);
	const float u = fx - i, v = fz - j;
	const float a = alt_[j * gnx_ + i], b = alt_[j * gnx_ + i + 1];
	const float c = alt_[(j + 1) * gnx_ + i], d = alt_[(j + 1) * gnx_ + i + 1];
	return (a * (1 - u) + b * u) * (1 - v) + (c * (1 - u) + d * u) * v;
}

void Enxame::amostrar_campo(float x, float z, float &dx, float &dz) const {
	const float fx = std::clamp((x - gx0_) / gp_ - 0.5f, 0.0f, float(gnx_ - 1));
	const float fz = std::clamp((z - gz0_) / gp_ - 0.5f, 0.0f, float(gnz_ - 1));
	const int i = std::min(int(fx), gnx_ - 2);
	const int j = std::min(int(fz), gnz_ - 2);
	const float u = fx - i, v = fz - j;
	const int a = j * gnx_ + i, b = a + 1, c = a + gnx_, d = c + 1;
	dx = (fdx_[a] * (1 - u) + fdx_[b] * u) * (1 - v) + (fdx_[c] * (1 - u) + fdx_[d] * u) * v;
	dz = (fdz_[a] * (1 - u) + fdz_[b] * u) * (1 - v) + (fdz_[c] * (1 - u) + fdz_[d] * u) * v;
	const float l = std::sqrt(dx * dx + dz * dz);
	if (l > 1e-4f) {
		dx /= l;
		dz /= l;
	} else {
		dx = dz = 0.0f;
	}
}

// Dijkstra de 8 vizinhos a partir dos alvos (doc §12.2). A ladeira custa mais; o chão fechado não entra; a
// estrutura entra, mas custa pela vida (o enxame morde o ponto mais fraco); a diagonal não corta quina. Cada
// célula aponta para o vizinho de menor distância.
void Enxame::calcular_campo() {
	const double t0 = agora_ms();
	const int total = gnx_ * gnz_;
	std::fill(dist_.begin(), dist_.end(), SEM_CAMINHO);
	using Par = std::pair<float, int>;
	std::priority_queue<Par, std::vector<Par>, std::greater<Par>> fila;
	for (const Vector3 &a : alvos_) {
		const int c = celula(a.x, a.z);
		if (c >= 0 && !bloq_[c]) {
			dist_[c] = 0.0f;
			fila.push({ 0.0f, c });
		}
	}
	std::vector<float> mult(estruturas_.size(), 1.0f);
	for (size_t e = 0; e < estruturas_.size(); e++) {
		if (estruturas_[e].viva) {
			mult[e] = std::min(250.0f, 1.0f + estruturas_[e].vida / CUSTO_VIDA);
		}
	}
	auto quina = [&](int c) { return bloq_[c] != 0 || estr_[c] >= 0; };
	static const int DX[8] = { 1, -1, 0, 0, 1, 1, -1, -1 };
	static const int DZ[8] = { 0, 0, 1, -1, 1, -1, 1, -1 };
	static const float DC[8] = { 1, 1, 1, 1, 1.41421356f, 1.41421356f, 1.41421356f, 1.41421356f };
	while (!fila.empty()) {
		const auto [d, c] = fila.top();
		fila.pop();
		if (d > dist_[c]) {
			continue;
		}
		const int cx = c % gnx_, cz = c / gnx_;
		for (int k = 0; k < 8; k++) {
			const int nx = cx + DX[k], nz = cz + DZ[k];
			if (nx < 0 || nz < 0 || nx >= gnx_ || nz >= gnz_) {
				continue;
			}
			const int n = nz * gnx_ + nx;
			if (bloq_[n]) {
				continue;
			}
			if (k >= 4 && (quina(cz * gnx_ + nx) || quina(nz * gnx_ + cx))) {
				continue;
			}
			const float ladeira = std::fabs(alt_[n] - alt_[c]) / gp_;
			const float m = estr_[n] >= 0 ? mult[estr_[n]] : 1.0f;
			const float nd = d + DC[k] * (1.0f + 3.0f * ladeira) * m;
			if (nd < dist_[n]) {
				dist_[n] = nd;
				fila.push({ nd, n });
			}
		}
	}
	for (int c = 0; c < total; c++) {
		fdx_[c] = fdz_[c] = 0.0f;
		if (bloq_[c] || dist_[c] == SEM_CAMINHO || dist_[c] == 0.0f) {
			continue;
		}
		const int cx = c % gnx_, cz = c / gnx_;
		float melhor = dist_[c];
		int mk = -1;
		for (int k = 0; k < 8; k++) {
			const int nx = cx + DX[k], nz = cz + DZ[k];
			if (nx < 0 || nz < 0 || nx >= gnx_ || nz >= gnz_) {
				continue;
			}
			const int n = nz * gnx_ + nx;
			if (bloq_[n] || (k >= 4 && (quina(cz * gnx_ + nx) || quina(nz * gnx_ + cx)))) {
				continue;
			}
			if (dist_[n] < melhor) {
				melhor = dist_[n];
				mk = k;
			}
		}
		if (mk >= 0) {
			const float l = DC[mk];
			fdx_[c] = DX[mk] / l;
			fdz_[c] = DZ[mk] / l;
		}
	}
	campo_sujo_ = false;
	ms_campo_ = float(agora_ms() - t0);
}

int Enxame::hcelula(float x, float z) const {
	const int i = std::clamp(int((x - gx0_) / hp_), 0, hnx_ - 1);
	const int j = std::clamp(int((z - gz0_) / hp_), 0, hnz_ - 1);
	return j * hnx_ + i;
}

// Contagem por célula e ordem por célula (counting sort): hini_[c]..hini_[c+1] são os índices em hord_.
void Enxame::montar_hash() {
	std::fill(hini_.begin(), hini_.end(), 0);
	for (int i = 0; i < n_; i++) {
		const int c = hcelula(px_[i], pz_[i]);
		hcel_[i] = c;
		hini_[c + 1]++;
	}
	for (size_t c = 1; c < hini_.size(); c++) {
		hini_[c] += hini_[c - 1];
	}
	std::vector<int> cursor(hini_.begin(), hini_.end() - 1);
	for (int i = 0; i < n_; i++) {
		hord_[cursor[hcel_[i]]++] = i;
	}
}

template <typename F>
void Enxame::na_caixa(float x0, float z0, float x1, float z1, F &&fn) const {
	if (hnx_ == 0) {
		return;
	}
	const int i0 = std::clamp(int((x0 - gx0_) / hp_), 0, hnx_ - 1);
	const int i1 = std::clamp(int((x1 - gx0_) / hp_), 0, hnx_ - 1);
	const int j0 = std::clamp(int((z0 - gz0_) / hp_), 0, hnz_ - 1);
	const int j1 = std::clamp(int((z1 - gz0_) / hp_), 0, hnz_ - 1);
	for (int j = j0; j <= j1; j++) {
		for (int i = i0; i <= i1; i++) {
			const int c = j * hnx_ + i;
			for (int k = hini_[c]; k < hini_[c + 1]; k++) {
				const int idx = hord_[k];
				if (idx < n_ && vivo_[idx]) {
					fn(idx);
				}
			}
		}
	}
}

void Enxame::ferir(int i, float dano) {
	if (!vivo_[i]) {
		return;
	}
	vida_[i] -= dano;
	golpe_[i] = 1.0f;
	if (vida_[i] > 0.0f) {
		return;
	}
	vivo_[i] = 0;
	vivos_--;
	mortos_++;
	if (cap_carc_ > 0) {
		Carcaca &c = carc_[carc_prox_];
		if (c.idade >= carc_vida_) {
			carc_ativas_++;
		}
		// Quem voava, pulava ou estava grudado cai no chão.
		c = { px_[i], altura(px_[i], pz_[i]), pz_[i], head_[i], esc_[i] * especies_[esp_[i]].escala, tom_[i], 0.0f, esp_[i] };
		carc_prox_ = (carc_prox_ + 1) % cap_carc_;
	}
}

void Enxame::tirar(int i) {
	if (!vivo_[i]) {
		return;
	}
	vivo_[i] = 0;
	vivos_--;
}

void Enxame::compactar() {
	int w = 0;
	for (int r = 0; r < n_; r++) {
		if (!vivo_[r]) {
			continue;
		}
		if (w != r) {
			for (auto *v : { &px_, &py_, &pz_, &ox_, &oy_, &oz_, &vx_, &vy_, &vz_, &head_, &ohead_, &fase_, &ofase_, &vida_, &golpe_, &mord_, &tom_, &esc_, &t_est_, &espera_, &offx_, &offy_, &offz_ }) {
				(*v)[w] = (*v)[r];
			}
			esp_[w] = esp_[r];
			est_[w] = est_[r];
			presa_[w] = presa_[r];
			vivo_[w] = 1;
		}
		w++;
	}
	for (int r = w; r < n_; r++) {
		vivo_[r] = 0;
	}
	n_ = w;
}

// ------------------------------------------------------------------ simulação

void Enxame::passo(float dt) {
	if (gnx_ == 0 || max_ == 0) {
		return;
	}
	const double t0 = agora_ms();
	campo_t_ += dt;
	if (campo_sujo_ || (vida_mudou_ && campo_t_ >= CAMPO_INTERVALO)) {
		calcular_campo();
		campo_t_ = 0.0f;
		vida_mudou_ = false;
	}
	compactar();

	// Fila de saída: entra quem cabe.
	int cota = por_passo_;
	for (auto &o : fila_) {
		while (o.resta > 0 && cota > 0 && n_ < max_) {
			const float a = sorte() * 2.0f * PI_F;
			const float r = std::sqrt(sorte()) * o.raio;
			float x = o.centro.x + std::cos(a) * r;
			float z = o.centro.z + std::sin(a) * r;
			if (bloqueado(x, z)) {
				x = o.centro.x;
				z = o.centro.z;
			}
			const int i = n_++;
			const Especie &e = especies_[o.esp];
			px_[i] = ox_[i] = x;
			pz_[i] = oz_[i] = z;
			py_[i] = oy_[i] = altura(x, z) + (e.voa ? ALTURA_VOO * (0.7f + 0.6f * sorte()) : 0.0f);
			vx_[i] = vy_[i] = vz_[i] = 0.0f;
			head_[i] = ohead_[i] = sorte() * 2.0f * PI_F;
			fase_[i] = ofase_[i] = sorte();
			esp_[i] = uint8_t(o.esp);
			vida_[i] = e.vida;
			golpe_[i] = 0.0f;
			mord_[i] = sorte() * INTERVALO_MORDIDA;
			tom_[i] = sorte();
			esc_[i] = 0.9f + 0.25f * sorte();
			est_[i] = ANDA;
			t_est_[i] = 0.0f;
			espera_[i] = sorte() * BOTE_ESPERA;
			presa_[i] = 0;
			offx_[i] = offy_[i] = offz_[i] = 0.0f;
			mord_cel_[i] = -1;
			vivo_[i] = 1;
			vivos_++;
			o.resta--;
			cota--;
		}
	}
	fila_.erase(std::remove_if(fila_.begin(), fila_.end(), [](const Ordem &o) { return o.resta <= 0; }), fila_.end());

	// Guarda o tick anterior para a tela interpolar.
	std::memcpy(ox_.data(), px_.data(), sizeof(float) * n_);
	std::memcpy(oy_.data(), py_.data(), sizeof(float) * n_);
	std::memcpy(oz_.data(), pz_.data(), sizeof(float) * n_);
	std::memcpy(ohead_.data(), head_.data(), sizeof(float) * n_);
	std::memcpy(ofase_.data(), fase_.data(), sizeof(float) * n_);

	montar_hash();

	// Quantos já estão grudados em cada presa (o saltador só gruda se houver vaga).
	for (int p = 0; p < PRESAS_MAX; p++) {
		presos_n_[p] = 0;
	}
	for (int i = 0; i < n_; i++) {
		if (vivo_[i] && est_[i] == PRESO && presa_[i] < PRESAS_MAX) {
			presos_n_[presa_[i]]++;
		}
	}

	// O movimento roda em lotes nas threads da Godot. Cada inseto lê os vizinhos na posição do tick anterior
	// (ox_, oz_) e escreve só a própria vaga, então os lotes não se pisam.
	tick_dt_ = dt;
	tick_++;
	const int lotes = n_ < 2000 ? 1 : LOTES;
	for (int l = 0; l < LOTES; l++) {
		dano_alvo_lote_[l] = 0.0f;
		saltos_lote_[l] = 0;
		for (int p = 0; p < PRESAS_MAX; p++) {
			dano_presa_lote_[l][p] = 0.0f;
		}
	}
	lotes_ = lotes;
	if (lotes == 1) {
		mover_lote(0);
	} else {
		WorkerThreadPool *wtp = WorkerThreadPool::get_singleton();
		const int64_t grupo = wtp->add_group_task(callable_mp(this, &Enxame::mover_lote), lotes, -1, true, "enxame");
		wtp->wait_for_group_task_completion(grupo);
	}
	for (int l = 0; l < lotes; l++) {
		dano_alvo_ += dano_alvo_lote_[l];
		saltos_muro_ += saltos_lote_[l];
		for (int p = 0; p < PRESAS_MAX; p++) {
			dano_presa_[p] += dano_presa_lote_[l][p];
		}
	}
	morder_estruturas(dt);
	for (int l = 0; l < lotes; l++) {
		cuspes_.insert(cuspes_.end(), pedidos_lote_[l].begin(), pedidos_lote_[l].end());
		pedidos_lote_[l].clear();
	}
	mover_cuspes(dt);

	// Quem recuou e chegou à borda (ou cansou) some.
	for (int i = 0; i < n_; i++) {
		if (vivo_[i] && est_[i] == RECUA) {
			const float dx = px_[i] - recua_.x, dz = pz_[i] - recua_.z;
			if (t_est_[i] > RECUO_TEMPO || dx * dx + dz * dz < 100.0f) {
				tirar(i);
			}
		}
	}

	// Carcaças envelhecem.
	for (auto &c : carc_) {
		if (c.idade < carc_vida_) {
			c.idade += dt;
			if (c.idade >= carc_vida_) {
				carc_ativas_--;
			}
		}
	}
	ms_passo_ = float(agora_ms() - t0);
}

// Ruído sem estado (para as threads): o mesmo inseto no mesmo tick dá sempre o mesmo número.
float Enxame::ruido(int i, int salt) const {
	uint32_t h = uint32_t(i) * 0x9E3779B1u ^ uint32_t(tick_) * 0x85EBCA77u ^ uint32_t(salt) * 0xC2B2AE3Du;
	h ^= h >> 15;
	h *= 0x2C1B3C6Du;
	h ^= h >> 12;
	h *= 0x297A2D39u;
	h ^= h >> 15;
	return float(h >> 8) * (1.0f / 16777216.0f);
}

void Enxame::mover_lote(int lote) {
	const float dt = tick_dt_;
	const int ini = int(int64_t(n_) * lote / lotes_);
	const int fim = int(int64_t(n_) * (lote + 1) / lotes_);
	const float alcance2_persegue = persegue_ * persegue_;
	const float acel = std::min(1.0f, 6.0f * dt);
	const float vira = std::min(1.0f, 10.0f * dt);
	float *dano_presa = dano_presa_lote_[lote];
	std::vector<Cuspe> &pedidos = pedidos_lote_[lote];
	pedidos.clear();
	float dano_alvo = 0.0f;
	int saltos = 0;
	for (int i = ini; i < fim; i++) {
		mord_cel_[i] = -1;
		if (!vivo_[i]) {
			continue;
		}
		const Especie &e = especies_[esp_[i]];
		const float raio = e.raio * esc_[i];
		const float vel = e.vel * (0.85f + 0.3f * tom_[i]);
		const float x = ox_[i], y = oy_[i], z = oz_[i];
		mord_[i] = std::max(0.0f, mord_[i] - dt);
		golpe_[i] = std::max(0.0f, golpe_[i] - dt * 4.0f);
		espera_[i] = std::max(0.0f, espera_[i] - dt);
		t_est_[i] += dt;

		// ---- grudado numa presa: anda com ela e morde ----
		if (est_[i] == PRESO) {
			const int p = presa_[i];
			if (p < n_presas_) {
				const Presa &pr = presas_[p];
				px_[i] = pr.pos.x + offx_[i];
				py_[i] = pr.pos.y + offy_[i];
				pz_[i] = pr.pos.z + offz_[i];
				vx_[i] = vz_[i] = 0.0f;
				head_[i] = std::atan2(-offx_[i], -offz_[i]); // de frente para a presa
				fase_[i] = ofase_[i] + 1.5f * dt;
				if (mord_[i] <= 0.0f) {
					dano_presa[p] += e.mordida;
					mord_[i] = INTERVALO_PRESO * (0.8f + 0.4f * ruido(i, 4));
				}
				continue;
			}
			// A presa sumiu: cai.
			est_[i] = ATORDOADO;
			t_est_[i] = 0.0f;
			vx_[i] = vy_[i] = vz_[i] = 0.0f;
		}

		// ---- sacudido: voa longe, cai e fica tonto ----
		if (est_[i] == ATORDOADO) {
			float nx = x + vx_[i] * dt, nz = z + vz_[i] * dt;
			if (bloqueado(nx, nz) && !bloqueado(x, z)) {
				nx = x;
				nz = z;
				vx_[i] = vz_[i] = 0.0f;
			}
			float ny = y + vy_[i] * dt;
			vy_[i] -= GRAVIDADE * dt;
			const float chao = altura(nx, nz);
			if (ny <= chao) {
				ny = chao;
				vy_[i] = 0.0f;
				vx_[i] *= 0.6f;
				vz_[i] *= 0.6f;
			}
			px_[i] = nx;
			py_[i] = ny;
			pz_[i] = nz;
			head_[i] = ohead_[i] + 6.0f * dt; // gira no ar
			fase_[i] = ofase_[i] + 2.0f * dt;
			if (t_est_[i] >= TEMPO_TONTO && ny <= chao + 0.01f) {
				est_[i] = ANDA;
				t_est_[i] = 0.0f;
				espera_[i] = BOTE_ESPERA;
			}
			continue;
		}

		// ---- saltador pulando o muro ----
		if (est_[i] == SALTO_MURO) {
			const float f = std::min(1.0f, t_est_[i] / SALTO_TEMPO);
			float nx = x + vx_[i] * dt, nz = z + vz_[i] * dt;
			if (f >= 1.0f) {
				nx = offx_[i];
				nz = offz_[i];
				est_[i] = ANDA;
				t_est_[i] = 0.0f;
				espera_[i] = BOTE_ESPERA;
				vx_[i] *= 0.3f;
				vz_[i] *= 0.3f;
			}
			const float y1 = altura(offx_[i], offz_[i]);
			px_[i] = nx;
			pz_[i] = nz;
			py_[i] = offy_[i] + (y1 - offy_[i]) * f + SALTO_ALTURA * 4.0f * f * (1.0f - f);
			head_[i] = ohead_[i];
			fase_[i] = ofase_[i] + 0.5f * dt;
			continue;
		}

		// ---- quem voa (zumbidor) ----
		if (e.voa) {
			const float chao = altura(x, z);
			const float balanco = 0.4f * std::sin((fase_[i] + tom_[i]) * 2.3f);
			float tx = x, tz = z, ty = chao + ALTURA_VOO + balanco;
			int alvo_p = -1;
			bool mordendo = false;
			if (est_[i] == RECUA) {
				tx = recua_.x;
				tz = recua_.z;
			} else {
				// A presa mais perto; quem está no ar conta como duas vezes mais perto.
				float melhor = VOO_CACA * VOO_CACA;
				for (int p = 0; p < n_presas_; p++) {
					const float rx = presas_[p].pos.x - x, rz = presas_[p].pos.z - z;
					float d2 = rx * rx + rz * rz;
					if (presas_[p].ar) {
						d2 *= 0.25f;
					}
					if (d2 < melhor) {
						melhor = d2;
						alvo_p = p;
					}
				}
				if (alvo_p >= 0) {
					const Presa &pr = presas_[alvo_p];
					tx = pr.pos.x;
					tz = pr.pos.z;
					const float rx = tx - x, rz = tz - z;
					const float dh = std::sqrt(rx * rx + rz * rz);
					const float cy = pr.pos.y + 0.6f; // o meio do corpo
					if (dh < 8.0f) {
						ty = cy + 0.3f * balanco;
					}
					const float dy = (y + 0.45f * e.escala * esc_[i]) - cy;
					const float lim = raio + pr.raio + ALCANCE_MORDIDA;
					if (dh * dh + dy * dy <= lim * lim) {
						mordendo = true;
						if (mord_[i] <= 0.0f) {
							dano_presa[alvo_p] += e.mordida;
							mord_[i] = INTERVALO_MORDIDA * (0.8f + 0.4f * ruido(i, 1));
						}
					}
				} else if (!alvos_.empty()) {
					tx = alvos_[0].x;
					tz = alvos_[0].z;
					const float rx = tx - x, rz = tz - z;
					if (rx * rx + rz * rz < 36.0f) {
						// Em cima do módulo: desce e morde a estrutura dele (ou o alvo, sem estrutura).
						mordendo = true;
						const int c = estrutura_em(tx, tz);
						if (c >= 0) {
							mord_cel_[i] = c;
						} else if (mord_[i] <= 0.0f) {
							dano_alvo += e.mordida;
							mord_[i] = INTERVALO_MORDIDA * (0.8f + 0.4f * ruido(i, 2));
						}
						ty = alvos_[0].y + 7.0f + balanco;
					}
				}
			}
			float dx = tx - x, dz = tz - z;
			const float l = std::sqrt(dx * dx + dz * dz);
			if (l > 1e-3f) {
				dx /= l;
				dz /= l;
			} else {
				dx = dz = 0.0f;
			}
			// Nuvem, não fila: um vaivém de lado.
			const float lado = 0.45f * std::sin(t_est_[i] * 2.1f + tom_[i] * 6.28f);
			const float qx = dx - dz * lado, qz = dz + dx * lado;
			const float quer = mordendo ? vel * 0.15f : vel;
			float vx = vx_[i] + (qx * quer - vx_[i]) * acel;
			float vz = vz_[i] + (qz * quer - vz_[i]) * acel;
			// Separação só entre quem voa.
			float sx = 0.0f, sz = 0.0f;
			int vistos = 0;
			const int hc = hcel_[i];
			const int hi = hc % hnx_, hj = hc / hnx_;
			for (int j = std::max(0, hj - 1); j <= std::min(hnz_ - 1, hj + 1) && vistos < VIZINHOS_MAX; j++) {
				for (int k = std::max(0, hi - 1); k <= std::min(hnx_ - 1, hi + 1) && vistos < VIZINHOS_MAX; k++) {
					const int c = j * hnx_ + k;
					for (int q = hini_[c]; q < hini_[c + 1] && vistos < VIZINHOS_MAX; q++) {
						const int o = hord_[q];
						if (o == i || !vivo_[o] || !especies_[esp_[o]].voa) {
							continue;
						}
						const float ox = x - ox_[o], oz = z - oz_[o];
						const float soma = (raio + especies_[esp_[o]].raio * esc_[o]) * 1.6f;
						const float d2 = ox * ox + oz * oz;
						if (d2 >= soma * soma) {
							continue;
						}
						vistos++;
						if (d2 > 1e-8f) {
							const float d = std::sqrt(d2);
							sx += ox * (soma - d) / d;
							sz += oz * (soma - d) / d;
						}
					}
				}
			}
			const float nx = x + vx * dt + sx * 0.5f;
			const float nz = z + vz * dt + sz * 0.5f;
			const float sobe = 6.0f * dt;
			const float ny = std::max(altura(nx, nz) + 0.3f, y + std::clamp(ty - y, -sobe, sobe));
			px_[i] = nx;
			py_[i] = ny;
			pz_[i] = nz;
			vx_[i] = vx;
			vz_[i] = vz;
			if (vx * vx + vz * vz > 0.25f) {
				head_[i] = ohead_[i] + ang_dif(ohead_[i], std::atan2(vx, vz)) * vira;
			} else if (alvo_p >= 0) {
				head_[i] = ohead_[i] + ang_dif(ohead_[i], std::atan2(tx - nx, tz - nz)) * vira;
			}
			fase_[i] = ofase_[i] + 3.0f * dt;
			continue;
		}

		// ---- no chão: corredor e saltador ----
		float dx = 0.0f, dz = 0.0f;
		bool mordendo = false;
		int alvo_p = -1;
		if (est_[i] == BOTE) {
			// O bote: rápido, num arco, até a presa. Encostando nela, gruda (se houver vaga).
			const int p = presa_[i];
			const float f = std::min(1.0f, t_est_[i] / BOTE_TEMPO);
			if (p < n_presas_) {
				const Presa &pr = presas_[p];
				const float rx = pr.pos.x - x, rz = pr.pos.z - z;
				const float dh = std::sqrt(rx * rx + rz * rz);
				if (dh <= raio + pr.raio + 0.35f && std::fabs(y - pr.pos.y) < 1.8f) {
					if (presos_n_[p] < PRESOS_MAX) {
						const float a = std::atan2(x - pr.pos.x, z - pr.pos.z) + (ruido(i, 6) - 0.5f) * 0.8f;
						const float r = pr.raio + raio * 0.3f;
						est_[i] = PRESO;
						t_est_[i] = 0.0f;
						offx_[i] = std::sin(a) * r;
						offz_[i] = std::cos(a) * r;
						offy_[i] = 0.25f + 0.55f * ruido(i, 5);
						px_[i] = pr.pos.x + offx_[i];
						py_[i] = pr.pos.y + offy_[i];
						pz_[i] = pr.pos.z + offz_[i];
						head_[i] = std::atan2(-offx_[i], -offz_[i]);
						fase_[i] = ofase_[i];
						vx_[i] = vz_[i] = 0.0f;
						continue;
					}
					// Sem vaga: uma mordida só, e acaba o bote.
					dano_presa[p] += e.mordida;
					est_[i] = ANDA;
					t_est_[i] = 0.0f;
					espera_[i] = BOTE_ESPERA;
				} else if (dh > 1e-3f) {
					vx_[i] = rx / dh * vel * BOTE_VEL;
					vz_[i] = rz / dh * vel * BOTE_VEL;
				}
			}
			if (est_[i] == BOTE) {
				float nx = x + vx_[i] * dt, nz = z + vz_[i] * dt;
				if (bloqueado(nx, nz) && !bloqueado(x, z)) {
					nx = x;
					nz = z;
				}
				px_[i] = nx;
				pz_[i] = nz;
				py_[i] = altura(nx, nz) + BOTE_ALTURA * 4.0f * f * (1.0f - f);
				head_[i] = ohead_[i] + ang_dif(ohead_[i], std::atan2(vx_[i], vz_[i])) * vira;
				fase_[i] = ofase_[i] + 0.2f * dt;
				if (f >= 1.0f) {
					est_[i] = ANDA;
					t_est_[i] = 0.0f;
					espera_[i] = BOTE_ESPERA;
					vx_[i] *= 0.4f;
					vz_[i] *= 0.4f;
				}
				continue;
			}
		}
		if (est_[i] == RECUA) {
			const float rx = recua_.x - x, rz = recua_.z - z;
			const float l = std::sqrt(rx * rx + rz * rz);
			if (l > 1e-3f) {
				dx = rx / l;
				dz = rz / l;
			}
		} else {
			// Perto de uma presa, vai direto nela (a mais perto ao alcance).
			float melhor = alcance2_persegue;
			for (int p = 0; p < n_presas_; p++) {
				const float rx = presas_[p].pos.x - x, rz = presas_[p].pos.z - z;
				const float d2 = rx * rx + rz * rz;
				if (d2 < melhor) {
					melhor = d2;
					alvo_p = p;
				}
			}
			if (alvo_p >= 0) {
				const Presa &pr = presas_[alvo_p];
				const float rx = pr.pos.x - x, rz = pr.pos.z - z;
				const float d = std::sqrt(melhor);
				if (d <= raio + pr.raio + ALCANCE_MORDIDA) {
					mordendo = true;
					// Acima do chão (voando), ninguém do chão morde (doc §12.2).
					if (!pr.ar && mord_[i] <= 0.0f) {
						dano_presa[alvo_p] += e.mordida;
						mord_[i] = INTERVALO_MORDIDA * (0.8f + 0.4f * ruido(i, 1));
					}
				} else if (e.salta && espera_[i] <= 0.0f && d < BOTE_ALCANCE && pr.pos.y - altura(pr.pos.x, pr.pos.z) < 2.5f && presos_n_[alvo_p] < PRESOS_MAX) {
					est_[i] = BOTE;
					t_est_[i] = 0.0f;
					presa_[i] = uint8_t(alvo_p);
					vx_[i] = rx / d * vel * BOTE_VEL;
					vz_[i] = rz / d * vel * BOTE_VEL;
				}
				if (d > 1e-3f) {
					dx = rx / d;
					dz = rz / d;
				}
				// O cuspidor para a 8 m da presa e cospe (quem está no ar também leva).
				if (e.cospe && !mordendo && d < CUSPE_ALCANCE) {
					mordendo = true;
					if (espera_[i] <= 0.0f) {
						lancar_cuspe(Vector3(x, y + 0.8f * e.escala * esc_[i], z), pr.pos + Vector3(0.0f, 0.6f, 0.0f), pedidos);
						espera_[i] = CUSPE_INTERVALO * (0.85f + 0.3f * ruido(i, 7));
					}
				}
			}
			if (!mordendo && dx == 0.0f && dz == 0.0f) {
				const int c = celula(x, z);
				if (c >= 0 && dist_[c] < ALVO_PERTO / gp_ && estr_[c] < 0) {
					mordendo = true;
					if (mord_[i] <= 0.0f) {
						dano_alvo += e.mordida;
						mord_[i] = INTERVALO_MORDIDA * (0.8f + 0.4f * ruido(i, 2));
					}
				} else {
					amostrar_campo(x, z, dx, dz);
					if (dx == 0.0f && dz == 0.0f && !alvos_.empty()) {
						// Fora do campo (sem caminho): reto para o primeiro alvo.
						const float ax = alvos_[0].x - x, az = alvos_[0].z - z;
						const float l = std::sqrt(ax * ax + az * az);
						if (l > 1e-3f) {
							dx = ax / l;
							dz = az / l;
						}
					}
				}
			}
		}
		// O cuspidor vê uma estrutura a até 8 m no caminho: para e cospe nela.
		if (e.cospe && !mordendo && alvo_p < 0 && est_[i] == ANDA && (dx != 0.0f || dz != 0.0f)) {
			for (int k = 1; k <= int(CUSPE_ALCANCE / gp_); k++) {
				const int cs = estrutura_em(x + dx * gp_ * k, z + dz * gp_ * k);
				if (cs < 0) {
					continue;
				}
				mordendo = true;
				if (espera_[i] <= 0.0f) {
					const float cx = gx0_ + (float(cs % gnx_) + 0.5f) * gp_;
					const float cz = gz0_ + (float(cs / gnx_) + 0.5f) * gp_;
					lancar_cuspe(Vector3(x, y + 0.8f * e.escala * esc_[i], z), Vector3(cx, altura(cx, cz) + 0.8f, cz), pedidos);
					espera_[i] = CUSPE_INTERVALO * (0.85f + 0.3f * ruido(i, 7));
				}
				break;
			}
		}
		// Uma estrutura logo na frente: morde (ou, sendo saltador com a pilha alta, pula o muro).
		const bool dentro = bloqueado(x, z); // nasceu ou foi empurrado para dentro de algo: deixa sair
		if (!mordendo && !dentro && (dx != 0.0f || dz != 0.0f)) {
			const float sonda = raio + 0.3f;
			const int cs = estrutura_em(x + dx * sonda, z + dz * sonda);
			if (cs >= 0) {
				const Estrutura &s = estruturas_[estr_[cs]];
				if (e.salta && est_[i] == ANDA && s.tipo == PAREDE && espera_[i] <= 0.0f && mtick_[cs] == tick_ - 1 && pn_[cs] >= SALTO_PILHA) {
					for (int k = 2; k <= 5; k++) {
						const float lx = x + dx * gp_ * k, lz = z + dz * gp_ * k;
						if (!bloqueado(lx, lz)) {
							est_[i] = SALTO_MURO;
							t_est_[i] = 0.0f;
							offx_[i] = lx;
							offz_[i] = lz;
							offy_[i] = y;
							vx_[i] = (lx - x) / SALTO_TEMPO;
							vz_[i] = (lz - z) / SALTO_TEMPO;
							head_[i] = std::atan2(dx, dz);
							saltos++;
							break;
						}
					}
					if (est_[i] == SALTO_MURO) {
						px_[i] = x;
						py_[i] = y;
						pz_[i] = z;
						fase_[i] = ofase_[i];
						continue;
					}
				}
				if (est_[i] != RECUA) {
					mord_cel_[i] = cs;
				}
				mordendo = true;
			}
		}
		const float quer = mordendo ? 0.0f : vel;
		float vx = vx_[i] + (dx * quer - vx_[i]) * acel;
		float vz = vz_[i] + (dz * quer - vz_[i]) * acel;

		// Separação: empurra para fora de quem encosta (na posição do tick anterior), com teto de vizinhos.
		float sx = 0.0f, sz = 0.0f;
		int vistos = 0;
		const int hc = hcel_[i];
		const int hi = hc % hnx_, hj = hc / hnx_;
		for (int j = std::max(0, hj - 1); j <= std::min(hnz_ - 1, hj + 1) && vistos < VIZINHOS_MAX; j++) {
			for (int k = std::max(0, hi - 1); k <= std::min(hnx_ - 1, hi + 1) && vistos < VIZINHOS_MAX; k++) {
				const int c = j * hnx_ + k;
				for (int q = hini_[c]; q < hini_[c + 1] && vistos < VIZINHOS_MAX; q++) {
					const int o = hord_[q];
					if (o == i || !vivo_[o] || especies_[esp_[o]].voa || est_[o] == SALTO_MURO || est_[o] == PRESO) {
						continue;
					}
					const float ox = x - ox_[o], oz = z - oz_[o];
					const float soma = raio + especies_[esp_[o]].raio * esc_[o];
					const float d2 = ox * ox + oz * oz;
					if (d2 >= soma * soma) {
						continue;
					}
					vistos++;
					if (d2 < 1e-8f) {
						const float a = ruido(i, 3 + o) * 2.0f * PI_F;
						sx += std::cos(a) * soma * 0.5f;
						sz += std::sin(a) * soma * 0.5f;
					} else {
						const float d = std::sqrt(d2);
						const float f = (soma - d) / d;
						sx += ox * f;
						sz += oz * f;
					}
				}
			}
		}
		// Encostado, não empurra: tira da velocidade a parte que vai contra quem está na frente. Sem isso o de trás
		// seguia a toda contra o da frente e a separação só desfazia metade, e a multidão virava um tapete
		// (dois ou três insetos por lugar). Assim quem não passa para e escorrega de lado, e a fila se forma.
		const float s2 = sx * sx + sz * sz;
		if (s2 > 1e-8f) {
			const float contra = vx * sx + vz * sz;
			if (contra < 0.0f) {
				vx -= sx * contra / s2;
				vz -= sz * contra / s2;
			}
		}
		float nx = x + vx * dt + sx * 0.5f;
		float nz = z + vz * dt + sz * 0.5f;

		// Bloqueio: escorrega pela parede.
		if (!dentro && bloqueado(nx, nz)) {
			if (!bloqueado(nx, z)) {
				nz = z;
			} else if (!bloqueado(x, nz)) {
				nx = x;
			} else {
				nx = x;
				nz = z;
			}
		}
		px_[i] = nx;
		pz_[i] = nz;
		py_[i] = altura(nx, nz);
		vx_[i] = vx;
		vz_[i] = vz;

		// Rumo e patas.
		const float mx = nx - x, mz = nz - z;
		const float anda = std::sqrt(mx * mx + mz * mz) / dt;
		if (anda > 0.3f) {
			head_[i] = ohead_[i] + ang_dif(ohead_[i], std::atan2(mx, mz)) * vira;
		} else if (mordendo && alvo_p >= 0) {
			head_[i] = ohead_[i] + ang_dif(ohead_[i], std::atan2(presas_[alvo_p].pos.x - nx, presas_[alvo_p].pos.z - nz)) * vira;
		} else if (mordendo && (dx != 0.0f || dz != 0.0f)) {
			head_[i] = ohead_[i] + ang_dif(ohead_[i], std::atan2(dx, dz)) * vira;
		}
		// Uma passada a cada 0,9 m do tamanho do bicho; mordendo, as patas mexem devagar.
		fase_[i] = ofase_[i] + (anda / (0.9f * e.escala * esc_[i]) + (mordendo ? 0.6f : 0.0f)) * dt;
	}
	dano_alvo_lote_[lote] = dano_alvo;
	saltos_lote_[lote] = saltos;
}

// ------------------------------------------------------------------ dano

int Enxame::area(const Vector3 &centro, float raio, float dano) {
	int mortos = 0;
	const float m = raio + 1.0f;
	na_caixa(centro.x - m, centro.z - m, centro.x + m, centro.z + m, [&](int i) {
		const Especie &e = especies_[esp_[i]];
		const float r = e.raio * esc_[i];
		const float cy = py_[i] + 0.45f * e.escala * esc_[i];
		const float dx = px_[i] - centro.x, dy = cy - centro.y, dz = pz_[i] - centro.z;
		const float lim = raio + r;
		if (dx * dx + dy * dy + dz * dz <= lim * lim) {
			ferir(i, dano);
			if (!vivo_[i]) {
				mortos++;
			}
		}
	});
	return mortos;
}

// O primeiro inseto no caminho de a até b: o índice e, em `t`, a fração do caminho; -1 se não há nenhum. Quem
// está grudado numa presa não entra (o tiro não acerta o bicho nas costas do robô: ele tem que se sacudir).
int Enxame::achar_no_segmento(const Vector3 &a, const Vector3 &b, float grossura, float &t_saida) const {
	const Vector3 ab = b - a;
	const float len2 = ab.length_squared();
	if (len2 < 1e-8f || n_ == 0 || hnx_ == 0) {
		return -1;
	}
	const float len = std::sqrt(len2);
	int melhor = -1;
	float melhor_t = 2.0f;
	// Anda pelo segmento em passos de meia célula do hash e olha a vizinhança de cada passo.
	const int passos = std::max(1, int(std::ceil(len / (hp_ * 0.5f))));
	int ultima = -1;
	for (int s = 0; s <= passos; s++) {
		const Vector3 p = a + ab * (float(s) / passos);
		const int c = hcelula(p.x, p.z);
		if (c == ultima) {
			continue;
		}
		ultima = c;
		const int ci = c % hnx_, cj = c / hnx_;
		for (int j = std::max(0, cj - 1); j <= std::min(hnz_ - 1, cj + 1); j++) {
			for (int k = std::max(0, ci - 1); k <= std::min(hnx_ - 1, ci + 1); k++) {
				const int hc = j * hnx_ + k;
				for (int q = hini_[hc]; q < hini_[hc + 1]; q++) {
					const int i = hord_[q];
					if (i >= n_ || !vivo_[i] || est_[i] == PRESO) {
						continue;
					}
					const Especie &e = especies_[esp_[i]];
					const Vector3 cen(px_[i], py_[i] + 0.45f * e.escala * esc_[i], pz_[i]);
					const float t = std::clamp((cen - a).dot(ab) / len2, 0.0f, 1.0f);
					const float lim = grossura + e.raio * esc_[i];
					if ((a + ab * t - cen).length_squared() <= lim * lim && t < melhor_t) {
						melhor_t = t;
						melhor = i;
					}
				}
			}
		}
		// Já achou um antes deste trecho: não precisa ir mais longe.
		if (melhor >= 0 && melhor_t * len < (float(s) / passos) * len - hp_ * 1.5f) {
			break;
		}
	}
	t_saida = melhor_t;
	return melhor;
}

// O tiro: fere o primeiro inseto do caminho e devolve {ponto, morreu, indice}; vazio se não bateu.
Dictionary Enxame::segmento(const Vector3 &a, const Vector3 &b, float grossura, float dano) {
	Dictionary r;
	float t = 0.0f;
	const int i = achar_no_segmento(a, b, grossura, t);
	if (i < 0) {
		return r;
	}
	const float f = couraca(i, a.x, a.z);
	ferir(i, dano * f);
	r["ponto"] = a + (b - a) * t;
	r["blindado"] = f < 1.0f;
	r["morreu"] = !vivo_[i];
	r["indice"] = i;
	return r;
}

// Só olha, sem ferir (para a mira): o ponto do primeiro inseto no caminho, ou Vector3(INF, INF, INF).
Vector3 Enxame::primeiro(const Vector3 &a, const Vector3 &b, float grossura) const {
	float t = 0.0f;
	const int i = achar_no_segmento(a, b, grossura, t);
	if (i < 0) {
		const float inf = std::numeric_limits<float>::infinity();
		return Vector3(inf, inf, inf);
	}
	return a + (b - a) * t;
}

int Enxame::cone(const Vector3 &origem, const Vector3 &direcao, float angulo, float alcance, float dano) {
	const Vector3 d = direcao.normalized();
	const float cosmin = std::cos(angulo);
	int mortos = 0;
	na_caixa(origem.x - alcance, origem.z - alcance, origem.x + alcance, origem.z + alcance, [&](int i) {
		const Vector3 v(px_[i] - origem.x, py_[i] + 0.4f - origem.y, pz_[i] - origem.z);
		const float l = v.length();
		// Grudado no robô, a espada pega mesmo atrás (é o golpe que limpa as costas).
		if (l < 1e-3f || l > alcance || (est_[i] != PRESO && v.dot(d) / l < cosmin)) {
			return;
		}
		ferir(i, dano * couraca(i, origem.x, origem.z));
		if (!vivo_[i]) {
			mortos++;
		}
	});
	return mortos;
}

// O arco elétrico (doc §6.2): acerta o primeiro inseto de `a` até `b` e pula para o mais perto ainda não
// acertado, a até `salto` m, `saltos` vezes no máximo. Devolve os pontos acertados, em ordem, para o desenho.
PackedVector3Array Enxame::cadeia(const Vector3 &a, const Vector3 &b, float salto, int saltos, float dano) {
	PackedVector3Array r;
	float t = 0.0f;
	int i = achar_no_segmento(a, b, 1.0f, t);
	std::vector<int> feitos;
	Vector3 de = a;
	while (i >= 0 && int(feitos.size()) < saltos) {
		feitos.push_back(i);
		const Especie &e = especies_[esp_[i]];
		const Vector3 p(px_[i], py_[i] + 0.45f * e.escala * esc_[i], pz_[i]);
		ferir(i, dano * couraca(i, de.x, de.z));
		r.push_back(p);
		de = p;
		int prox = -1;
		float melhor = salto * salto;
		na_caixa(p.x - salto, p.z - salto, p.x + salto, p.z + salto, [&](int o) {
			if (est_[o] == PRESO || std::find(feitos.begin(), feitos.end(), o) != feitos.end()) {
				return;
			}
			const float dx = px_[o] - p.x, dy = py_[o] - py_[i], dz = pz_[o] - p.z;
			const float d2 = dx * dx + dy * dy + dz * dz;
			if (d2 < melhor) {
				melhor = d2;
				prox = o;
			}
		});
		i = prox;
	}
	return r;
}

// A carapaça: o dano vindo de (sx, sz) vale `frente` se vem da frente do bicho, `costas` se vem de trás.
float Enxame::couraca(int i, float sx, float sz) const {
	const Especie &e = especies_[esp_[i]];
	if (e.frente == 1.0f && e.costas == 1.0f) {
		return 1.0f;
	}
	const float tx = sx - px_[i], tz = sz - pz_[i];
	const float l = std::sqrt(tx * tx + tz * tz);
	if (l < 1e-3f) {
		return 1.0f;
	}
	const float d = (std::sin(head_[i]) * tx + std::cos(head_[i]) * tz) / l;
	return d > 0.35f ? e.frente : (d < -0.35f ? e.costas : 1.0f);
}

// Um cuspe de ácido em arco, de `de` até `ate`, mais rápido perto e mais alto longe.
void Enxame::lancar_cuspe(const Vector3 &de, const Vector3 &ate, std::vector<Cuspe> &saida) const {
	const Vector3 d = ate - de;
	const float h = std::sqrt(d.x * d.x + d.z * d.z);
	const float dur = std::clamp(h / 12.0f, 0.35f, 0.9f);
	Cuspe c;
	c.p = de;
	c.v = Vector3(d.x / dur, (d.y + 0.5f * CUSPE_G * dur * dur) / dur, d.z / dur);
	c.dur = dur;
	saida.push_back(c);
}

// O ácido voa; ao chegar (ou bater no chão, ou num muro), respinga: fere as presas perto e corrói as estruturas
// em volta.
void Enxame::mover_cuspes(float dt) {
	int w = 0;
	for (size_t k = 0; k < cuspes_.size(); k++) {
		Cuspe c = cuspes_[k];
		c.p += c.v * dt;
		c.v.y -= CUSPE_G * dt;
		c.t += dt;
		const float chao = altura(c.p.x, c.p.z);
		const bool muro = estrutura_em(c.p.x, c.p.z) >= 0 && c.p.y < chao + 2.5f;
		if (c.t < c.dur && c.p.y > chao && !muro) {
			cuspes_[w++] = c;
			continue;
		}
		for (int p = 0; p < n_presas_; p++) {
			const Vector3 meio = presas_[p].pos + Vector3(0.0f, 0.6f, 0.0f);
			const float lim = CUSPE_RESPINGO + presas_[p].raio;
			if (meio.distance_squared_to(c.p) < lim * lim) {
				dano_presa_[p] += CUSPE_DANO;
				acido_presa_[p] += CUSPE_DANO;
			}
		}
		int feitas[9];
		int nf = 0;
		for (int oz = -1; oz <= 1; oz++) {
			for (int ox = -1; ox <= 1; ox++) {
				const int cel = estrutura_em(c.p.x + ox * 1.4f, c.p.z + oz * 1.4f);
				if (cel < 0) {
					continue;
				}
				const int e = estr_[cel];
				if (std::find(feitas, feitas + nf, e) != feitas + nf) {
					continue;
				}
				feitas[nf++] = e;
				Estrutura &s = estruturas_[e];
				if (!s.viva) {
					continue;
				}
				s.vida -= CUSPE_DANO_ESTR;
				vida_mudou_ = true;
				if (s.vida <= 0.0f) {
					derrubar(e);
				}
			}
		}
		if (respingos_.size() < 512) {
			respingos_.push_back(c.p);
		}
	}
	cuspes_.resize(w);
}

PackedInt32Array Enxame::perto(const Vector3 &ponto, float raio, int maximo) const {
	PackedInt32Array r;
	const float r2 = raio * raio;
	na_caixa(ponto.x - raio, ponto.z - raio, ponto.x + raio, ponto.z + raio, [&](int i) {
		if (r.size() >= maximo) {
			return;
		}
		const float dx = px_[i] - ponto.x, dz = pz_[i] - ponto.z;
		if (dx * dx + dz * dz <= r2) {
			r.push_back(i);
		}
	});
	return r;
}

// O inseto mais perto de `ponto` até `raio` (para as torres): o meio do corpo dele, ou INF se não há nenhum.
// Quem está grudado numa presa fica de fora (a torre não atira no robô).
Vector3 Enxame::mais_perto(const Vector3 &ponto, float raio) const {
	const float inf = std::numeric_limits<float>::infinity();
	Vector3 r(inf, inf, inf);
	float melhor = raio * raio;
	na_caixa(ponto.x - raio, ponto.z - raio, ponto.x + raio, ponto.z + raio, [&](int i) {
		if (est_[i] == PRESO) {
			return;
		}
		const Especie &e = especies_[esp_[i]];
		const float cy = py_[i] + 0.45f * e.escala * esc_[i];
		const float dx = px_[i] - ponto.x, dy = cy - ponto.y, dz = pz_[i] - ponto.z;
		const float d2 = dx * dx + dy * dy + dz * dz;
		if (d2 < melhor) {
			melhor = d2;
			r = Vector3(px_[i], cy, pz_[i]);
		}
	});
	return r;
}

int Enxame::contar(const Vector3 &ponto, float raio) const {
	int t = 0;
	const float r2 = raio * raio;
	na_caixa(ponto.x - raio, ponto.z - raio, ponto.x + raio, ponto.z + raio, [&](int i) {
		const float dx = px_[i] - ponto.x, dz = pz_[i] - ponto.z;
		if (dx * dx + dz * dz <= r2) {
			t++;
		}
	});
	return t;
}

// Quantos de cada espécie (vivos e carcaças) há a até `raio` de `ponto`: o escâner do robô cataloga.
PackedInt32Array Enxame::especies_perto(const Vector3 &ponto, float raio) const {
	PackedInt32Array r;
	r.resize(ESPECIES);
	r.fill(0);
	const float r2 = raio * raio;
	na_caixa(ponto.x - raio, ponto.z - raio, ponto.x + raio, ponto.z + raio, [&](int i) {
		const float dx = px_[i] - ponto.x, dz = pz_[i] - ponto.z;
		if (dx * dx + dz * dz <= r2) {
			r.set(esp_[i], r[esp_[i]] + 1);
		}
	});
	for (const Carcaca &c : carc_) {
		if (c.idade >= carc_vida_) {
			continue;
		}
		const float dx = c.x - ponto.x, dz = c.z - ponto.z;
		if (dx * dx + dz * dz <= r2) {
			const int e = std::clamp(c.esp, 0, ESPECIES - 1);
			r.set(e, r[e] + 1);
		}
	}
	return r;
}

// A esquiva do robô sacode quem está grudado nele: saem voando para fora, com `dano`, e ficam tontos.
int Enxame::sacudir(int presa, float forca, float dano) {
	int t = 0;
	for (int i = 0; i < n_; i++) {
		if (!vivo_[i] || est_[i] != PRESO || presa_[i] != presa) {
			continue;
		}
		float ux = offx_[i], uz = offz_[i];
		const float l = std::sqrt(ux * ux + uz * uz);
		if (l > 1e-3f) {
			ux /= l;
			uz /= l;
		} else {
			ux = 1.0f;
			uz = 0.0f;
		}
		est_[i] = ATORDOADO;
		t_est_[i] = 0.0f;
		vx_[i] = ux * forca;
		vz_[i] = uz * forca;
		vy_[i] = 3.0f + forca * 0.3f;
		t++;
		ferir(i, dano);
	}
	if (presa >= 0 && presa < PRESAS_MAX) {
		presos_n_[presa] = 0;
	}
	return t;
}

int Enxame::presos(int presa) const {
	if (presa < 0 || presa >= PRESAS_MAX) {
		return 0;
	}
	return presos_n_[presa];
}

Vector3 Enxame::posicao(int i) const {
	ERR_FAIL_INDEX_V(i, n_, Vector3());
	return Vector3(px_[i], py_[i], pz_[i]);
}

float Enxame::tirar_dano_robo() {
	const float d = dano_presa_[0];
	dano_presa_[0] = 0.0f;
	return d;
}

float Enxame::tirar_dano_alvo() {
	const float d = dano_alvo_;
	dano_alvo_ = 0.0f;
	return d;
}

PackedFloat32Array Enxame::tirar_dano_presas() {
	PackedFloat32Array r;
	r.resize(n_presas_);
	for (int p = 0; p < n_presas_; p++) {
		r.set(p, dano_presa_[p]);
		dano_presa_[p] = 0.0f;
	}
	return r;
}

int Enxame::tirar_saltos_muro() {
	const int s = saltos_muro_;
	saltos_muro_ = 0;
	return s;
}

PackedFloat32Array Enxame::tirar_acido_presas() {
	PackedFloat32Array r;
	r.resize(PRESAS_MAX);
	for (int p = 0; p < PRESAS_MAX; p++) {
		r.set(p, acido_presa_[p]);
		acido_presa_[p] = 0.0f;
	}
	return r;
}

PackedVector3Array Enxame::tirar_respingos() {
	PackedVector3Array r;
	for (const Vector3 &p : respingos_) {
		r.push_back(p);
	}
	respingos_.clear();
	return r;
}

PackedVector3Array Enxame::cuspes() const {
	PackedVector3Array r;
	for (const Cuspe &c : cuspes_) {
		r.push_back(c.p);
	}
	return r;
}

// ------------------------------------------------------------------ carcaças

void Enxame::definir_vida_carcaca(float segundos) {
	carc_vida_ = std::max(10.0f, segundos);
}

// A carcaça mais perto de `ponto` até `raio` (no plano), ou INF.
Vector3 Enxame::carcaca_perto(const Vector3 &ponto, float raio) const {
	const float inf = std::numeric_limits<float>::infinity();
	Vector3 r(inf, inf, inf);
	float melhor = raio * raio;
	for (const Carcaca &c : carc_) {
		if (c.idade >= carc_vida_) {
			continue;
		}
		const float dx = c.x - ponto.x, dz = c.z - ponto.z;
		const float d2 = dx * dx + dz * dz;
		if (d2 < melhor) {
			melhor = d2;
			r = Vector3(c.x, c.y, c.z);
		}
	}
	return r;
}

int Enxame::carcacas_em(const Vector3 &ponto, float raio) const {
	int t = 0;
	const float r2 = raio * raio;
	for (const Carcaca &c : carc_) {
		if (c.idade >= carc_vida_) {
			continue;
		}
		const float dx = c.x - ponto.x, dz = c.z - ponto.z;
		if (dx * dx + dz * dz <= r2) {
			t++;
		}
	}
	return t;
}

// O coletor recolhe as carcaças em volta de `ponto` até juntar `maximo` de biomassa; devolve quanto juntou.
int Enxame::recolher_carcacas(const Vector3 &ponto, float raio, int maximo) {
	int t = 0;
	const float r2 = raio * raio;
	for (Carcaca &c : carc_) {
		if (t >= maximo) {
			break;
		}
		if (c.idade >= carc_vida_) {
			continue;
		}
		const float dx = c.x - ponto.x, dz = c.z - ponto.z;
		if (dx * dx + dz * dz > r2) {
			continue;
		}
		c.idade = carc_vida_;
		carc_ativas_--;
		t += std::max(1, int(std::lround(especies_[std::clamp(c.esp, 0, ESPECIES - 1)].biomassa)));
	}
	return t;
}

// ------------------------------------------------------------------ desenho

// O desenho de todas as espécies num só jogo de MultiMesh (a Etapa 0 e os testes).
void Enxame::ligar_desenho(const RID &perto, const RID &longe, const RID &carcacas, float dist_lod) {
	grupos_.clear();
	Grupo g;
	g.perto = perto;
	g.longe = longe;
	g.carc = carcacas;
	g.bp.resize(cap_perto_ * PASSO_BUF);
	g.bl.resize(max_ * PASSO_BUF);
	g.bc.resize(cap_carc_ * PASSO_BUF);
	grupos_.push_back(g);
	for (int e = 0; e < ESPECIES; e++) {
		grupo_de_[e] = 0;
	}
	dist_lod_ = dist_lod;
}

// Uma espécie com malha própria: os MultiMesh dela (com o mesmo número de instâncias dos de `ligar_desenho`).
void Enxame::ligar_desenho_especie(int esp, const RID &perto, const RID &longe, const RID &carcacas) {
	ERR_FAIL_INDEX(esp, ESPECIES);
	ERR_FAIL_COND_MSG(grupos_.empty(), "Enxame: chame ligar_desenho antes de ligar_desenho_especie");
	Grupo g;
	g.perto = perto;
	g.longe = longe;
	g.carc = carcacas;
	g.bp.resize(cap_perto_ * PASSO_BUF);
	g.bl.resize(max_ * PASSO_BUF);
	g.bc.resize(cap_carc_ * PASSO_BUF);
	grupo_de_[esp] = int(grupos_.size());
	grupos_.push_back(g);
}

// Interpola entre o tick anterior e este (alfa de 0 a 1) e escreve os buffers. Perto da câmera vai para a
// malha detalhada; o resto, para a simples. Dado livre do shader: (fase, golpe, espécie, morto). Quem está
// grudado é desenhado sobre a posição de agora da presa, sem interpolar.
void Enxame::desenhar(float alfa, const Vector3 &camera) {
	if (grupos_.empty()) {
		return;
	}
	const double t0 = agora_ms();
	RenderingServer *rs = RenderingServer::get_singleton();
	const float lod2 = dist_lod_ * dist_lod_;
	for (Grupo &g : grupos_) {
		g.np = g.nl = g.nc = 0;
	}
	n_perto_ = n_longe_ = 0;
	for (int i = 0; i < n_; i++) {
		if (!vivo_[i]) {
			continue;
		}
		float x, y, z, h;
		if (est_[i] == PRESO && presa_[i] < n_presas_) {
			const Presa &pr = presas_[presa_[i]];
			x = pr.pos.x + offx_[i];
			y = pr.pos.y + offy_[i];
			z = pr.pos.z + offz_[i];
			h = head_[i];
		} else {
			x = ox_[i] + (px_[i] - ox_[i]) * alfa;
			y = oy_[i] + (py_[i] - oy_[i]) * alfa;
			z = oz_[i] + (pz_[i] - oz_[i]) * alfa;
			h = ohead_[i] + ang_dif(ohead_[i], head_[i]) * alfa;
		}
		const float f = ofase_[i] + (fase_[i] - ofase_[i]) * alfa;
		const float s = especies_[esp_[i]].escala * esc_[i];
		const float t = tom_[i];
		const float dx = x - camera.x, dy = y - camera.y, dz = z - camera.z;
		Grupo &g = grupos_[grupo_de_[esp_[i]]];
		float *o;
		if (dx * dx + dy * dy + dz * dz < lod2 && n_perto_ < cap_perto_) {
			o = g.bp.ptrw() + (g.np++) * PASSO_BUF;
			n_perto_++;
		} else {
			o = g.bl.ptrw() + (g.nl++) * PASSO_BUF;
			n_longe_++;
		}
		escrever(o, x, y, z, h, s, 0.85f + 0.3f * t, 0.85f + 0.2f * (1.0f - t), 0.9f + 0.1f * t, f, golpe_[i], float(esp_[i]), 0.0f);
	}
	for (const Carcaca &c : carc_) {
		if (c.idade >= carc_vida_) {
			continue;
		}
		Grupo &g = grupos_[grupo_de_[std::clamp(c.esp, 0, ESPECIES - 1)]];
		// Nos últimos 8 s a carcaça afunda no chão.
		const float afunda = std::max(0.0f, c.idade - (carc_vida_ - 8.0f)) / 8.0f;
		escrever(g.bc.ptrw() + (g.nc++) * PASSO_BUF, c.x, c.y - afunda * 0.6f * c.esc, c.z, c.head, c.esc, 0.55f + 0.2f * c.tom, 0.5f, 0.5f, 0.0f, 0.0f, float(c.esp), 1.0f);
	}
	for (Grupo &g : grupos_) {
		if (g.perto.is_valid() && cap_perto_ > 0) {
			rs->multimesh_set_buffer(g.perto, g.bp);
			rs->multimesh_set_visible_instances(g.perto, g.np);
		}
		if (g.longe.is_valid()) {
			rs->multimesh_set_buffer(g.longe, g.bl);
			rs->multimesh_set_visible_instances(g.longe, g.nl);
		}
		if (g.carc.is_valid() && cap_carc_ > 0) {
			rs->multimesh_set_buffer(g.carc, g.bc);
			rs->multimesh_set_visible_instances(g.carc, g.nc);
		}
	}
	ms_desenho_ = float(agora_ms() - t0);
}

// ------------------------------------------------------------------ ligação com a Godot

void Enxame::_bind_methods() {
	ClassDB::bind_method(D_METHOD("configurar", "max_insetos", "max_perto", "max_carcacas"), &Enxame::configurar);
	ClassDB::bind_method(D_METHOD("definir_chao", "origem_x", "origem_z", "passo", "nx", "nz", "alturas"), &Enxame::definir_chao);
	ClassDB::bind_method(D_METHOD("bloquear", "x0", "z0", "x1", "z1", "sim"), &Enxame::bloquear);
	ClassDB::bind_method(D_METHOD("definir_alvos", "pontos"), &Enxame::definir_alvos);
	ClassDB::bind_method(D_METHOD("definir_especie", "esp", "vida", "velocidade", "raio", "escala", "mordida"), &Enxame::definir_especie);
	ClassDB::bind_method(D_METHOD("definir_robo", "pos", "no_ar"), &Enxame::definir_robo);
	ClassDB::bind_method(D_METHOD("definir_raio_robo", "raio"), &Enxame::definir_raio_robo);
	ClassDB::bind_method(D_METHOD("definir_perseguicao", "raio"), &Enxame::definir_perseguicao);
	ClassDB::bind_method(D_METHOD("definir_presas", "posicoes", "raios", "no_ar"), &Enxame::definir_presas);
	ClassDB::bind_method(D_METHOD("estrutura", "x0", "z0", "x1", "z1", "vida", "tipo"), &Enxame::estrutura);
	ClassDB::bind_method(D_METHOD("remover_estrutura", "id"), &Enxame::remover_estrutura);
	ClassDB::bind_method(D_METHOD("vida_estrutura", "id"), &Enxame::vida_estrutura);
	ClassDB::bind_method(D_METHOD("definir_vida_estrutura", "id", "vida"), &Enxame::definir_vida_estrutura);
	ClassDB::bind_method(D_METHOD("estruturas_caidas"), &Enxame::estruturas_caidas);
	ClassDB::bind_method(D_METHOD("definir_vida_carcaca", "segundos"), &Enxame::definir_vida_carcaca);
	ClassDB::bind_method(D_METHOD("carcaca_perto", "ponto", "raio"), &Enxame::carcaca_perto);
	ClassDB::bind_method(D_METHOD("carcacas_em", "ponto", "raio"), &Enxame::carcacas_em);
	ClassDB::bind_method(D_METHOD("recolher_carcacas", "ponto", "raio", "maximo"), &Enxame::recolher_carcacas);
	ClassDB::bind_method(D_METHOD("cadeia", "a", "b", "salto", "saltos", "dano"), &Enxame::cadeia);
	ClassDB::bind_method(D_METHOD("tirar_acido_presas"), &Enxame::tirar_acido_presas);
	ClassDB::bind_method(D_METHOD("tirar_respingos"), &Enxame::tirar_respingos);
	ClassDB::bind_method(D_METHOD("cuspes"), &Enxame::cuspes);
	ClassDB::bind_method(D_METHOD("soltar", "quantidade", "centro", "raio", "especie"), &Enxame::soltar);
	ClassDB::bind_method(D_METHOD("limpar"), &Enxame::limpar);
	ClassDB::bind_method(D_METHOD("recuar", "ponto"), &Enxame::recuar);
	ClassDB::bind_method(D_METHOD("passo", "dt"), &Enxame::passo);
	ClassDB::bind_method(D_METHOD("area", "centro", "raio", "dano"), &Enxame::area);
	ClassDB::bind_method(D_METHOD("segmento", "a", "b", "grossura", "dano"), &Enxame::segmento);
	ClassDB::bind_method(D_METHOD("primeiro", "a", "b", "grossura"), &Enxame::primeiro);
	ClassDB::bind_method(D_METHOD("cone", "origem", "direcao", "angulo", "alcance", "dano"), &Enxame::cone);
	ClassDB::bind_method(D_METHOD("perto", "ponto", "raio", "maximo"), &Enxame::perto);
	ClassDB::bind_method(D_METHOD("mais_perto", "ponto", "raio"), &Enxame::mais_perto);
	ClassDB::bind_method(D_METHOD("contar", "ponto", "raio"), &Enxame::contar);
	ClassDB::bind_method(D_METHOD("especies_perto", "ponto", "raio"), &Enxame::especies_perto);
	ClassDB::bind_method(D_METHOD("sacudir", "presa", "forca", "dano"), &Enxame::sacudir);
	ClassDB::bind_method(D_METHOD("presos", "presa"), &Enxame::presos);
	ClassDB::bind_method(D_METHOD("posicao", "i"), &Enxame::posicao);
	ClassDB::bind_method(D_METHOD("tirar_dano_robo"), &Enxame::tirar_dano_robo);
	ClassDB::bind_method(D_METHOD("tirar_dano_alvo"), &Enxame::tirar_dano_alvo);
	ClassDB::bind_method(D_METHOD("tirar_dano_presas"), &Enxame::tirar_dano_presas);
	ClassDB::bind_method(D_METHOD("tirar_saltos_muro"), &Enxame::tirar_saltos_muro);
	ClassDB::bind_method(D_METHOD("ligar_desenho", "perto", "longe", "carcacas", "dist_lod"), &Enxame::ligar_desenho);
	ClassDB::bind_method(D_METHOD("ligar_desenho_especie", "esp", "perto", "longe", "carcacas"), &Enxame::ligar_desenho_especie);
	ClassDB::bind_method(D_METHOD("desenhar", "alfa", "camera"), &Enxame::desenhar);
	ClassDB::bind_method(D_METHOD("altura", "x", "z"), &Enxame::altura);
	ClassDB::bind_method(D_METHOD("vivos"), &Enxame::vivos);
	ClassDB::bind_method(D_METHOD("vivos_especie", "esp"), &Enxame::vivos_especie);
	ClassDB::bind_method(D_METHOD("na_fila"), &Enxame::na_fila);
	ClassDB::bind_method(D_METHOD("mortos"), &Enxame::mortos);
	ClassDB::bind_method(D_METHOD("desenhados_perto"), &Enxame::desenhados_perto);
	ClassDB::bind_method(D_METHOD("desenhados_longe"), &Enxame::desenhados_longe);
	ClassDB::bind_method(D_METHOD("carcacas"), &Enxame::carcacas);
	ClassDB::bind_method(D_METHOD("ms_passo"), &Enxame::ms_passo);
	ClassDB::bind_method(D_METHOD("ms_desenho"), &Enxame::ms_desenho);
	ClassDB::bind_method(D_METHOD("ms_campo"), &Enxame::ms_campo);
}
