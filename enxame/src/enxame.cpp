// O enxame (doc §20 e §28). Portado da ideia do Outpost 7 (posto-avancado/src/sim/swarm.ts): campo de fluxo até
// os alvos, hash espacial para separar os vizinhos, fila de saída e carcaças. Aqui o robô e os coletores também
// são presas, os muros e prédios têm vida e são mordidos, o saltador gruda e o zumbidor voa (Etapa 1, doc §26).
// Desde a §28 a horda vem em ondas: chega numa frente larga, espera fora do alcance das torres e investe junta;
// em volta do robô só uns poucos atacam de cada vez, com o golpe armado à vista, e os outros cercam numa roda.
// O desenho dos corpos (as patas por IK) fica no enxame_corpo.cpp.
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
constexpr float ALVO_PERTO = 3.0f; // a essa distância de um alvo sem estrutura, o inseto para e morde
constexpr float INTERVALO_GOLPE = 1.3f; // entre um golpe e o próximo
constexpr float GOLPE_ARMA = 0.3f; // do começo do golpe (a foice sobe) até acertar: dá para esquivar
constexpr int VIZINHOS_MAX = 16;
constexpr float ONDA_JUNTA = 0.75f; // a onda investe com esse tanto esperando
constexpr float ONDA_MAX = 150.0f; // ou depois disso, de qualquer jeito
constexpr float ONDA_MIN = 10.0f; // mas espera pelo menos isso depois que o primeiro chega (dá tempo de ver)
// O arco de espera conta só as estruturas até aqui do módulo (doc §72): o extrator longe e o posto avançado não
// empurram a horda para além dos ninhos
constexpr float BASE_MEDIDA = 120.0f;

// Muros e prédios (doc §12.2, como no Outpost 7): cada mordida tira vida por segundo; só umas poucas cabem na
// frente de cada célula. No caminho, a célula de estrutura custa mais quanto mais vida tem: o enxame acha o
// ponto fraco sozinho.
constexpr float MORDIDA_ESTR = 2.0f; // vida por segundo de cada mordida, vezes a mordida da espécie
constexpr int VAGAS_MORDIDA = 3;
constexpr float CUSTO_VIDA = 40.0f; // cada 40 de vida custa uma célula a mais de caminho
constexpr float CAMPO_INTERVALO = 3.0f; // com vida mudando, o campo se refaz no máximo a cada tanto

// Saltador (doc §12.1): bote até 6 m, gruda na presa e morde até ser sacudido; pula o muro com a pilha alta.
constexpr float BOTE_ALCANCE = 6.0f;
constexpr float BOTE_TEMPO = 0.45f;
constexpr float BOTE_VEL = 3.0f; // vezes a velocidade dele
constexpr float BOTE_ALTURA = 0.9f;
constexpr float BOTE_ESPERA = 3.0f;
constexpr int PRESOS_MAX = 3; // grudados numa presa ao mesmo tempo
constexpr float INTERVALO_PRESO = 0.7f;
constexpr float SALTO_TEMPO = 0.8f;
constexpr float SALTO_ALTURA = 4.5f;
constexpr int SALTO_PILHA = 5; // quantos empurrando a célula do muro para o saltador pular
constexpr float TEMPO_TONTO = 1.2f;
constexpr float GRAVIDADE = 20.0f;

// Zumbidor: voa a uns 3 m, caça a presa até 45 m (quem voa chama mais) e não liga para muro.
constexpr float ALTURA_VOO = 3.0f;
constexpr float VOO_CACA = 45.0f;

// Cuspidor: fica longe da presa. Chegando a menos de CUSPE_PERTO, recua; até CUSPE_ALCANCE, para e cospe.
constexpr float CUSPE_PERTO = 6.0f;
constexpr float CUSPE_ALCANCE = 14.0f;
constexpr float CUSPE_MURO = 9.0f; // vê o muro no caminho a até isso e cospe nele
constexpr float CUSPE_INTERVALO = 2.4f;
constexpr float CUSPE_AVISO = 0.6f; // o gorgolejo vem esse tanto antes do cuspe (doc §116)
constexpr int AVISO_CUSPE = 4; // os eventos de som (doc §116): 4 o cuspidor vai cuspir, 5 a vespa mergulha
constexpr int AVISO_MERGULHO = 5;
constexpr float CUSPE_DANO = 8.0f; // na presa (no robô, come a blindagem primeiro)
constexpr float CUSPE_DANO_ESTR = 30.0f; // em cada estrutura no respingo
constexpr float CUSPE_G = 14.0f;
constexpr float CUSPE_RESPINGO = 1.4f;
constexpr float RECUO_TEMPO = 40.0f; // recuando, some depois disso mesmo sem chegar
constexpr float GUARDA_CACA = 55.0f; // os guardas de um ninho caçam até essa distância (doc §37)
constexpr float GUARDA_RODA = 6.0f; // e, sem ninguém, rondam a boca a esse tanto

// O estágio 3 (doc §76). O escavador: na hora de investir, longe da base, afunda na terra e anda embaixo dela até
// uma saída dentro da base, perto de um prédio do lado de onde veio; sai lá dentro e ataca como os outros.
constexpr float CAVA_TEMPO = 1.6f; // afundando
constexpr float CAVA_FUNDO = 2.2f; // m abaixo do chão, vezes a escala
constexpr float SAI_TEMPO = 1.3f; // saindo
constexpr float TUNEL_VEL = 3.0f; // m/s embaixo da terra
constexpr float TUNEL_MIN = 12.0f; // mas nunca menos que isso (o aviso no chão precisa de tempo)
constexpr float TUNEL_FORA = 6.0f; // cava a mais disso além do raio da base
constexpr float TUNEL_ENTRE = 0.8f; // saem um depois do outro
constexpr float TUNEL_FICA = 20.0f; // o buraco fica aberto
constexpr float TUNEL_JUNTA = 30.0f; // da mesma onda, cavando a até isso da entrada: o mesmo túnel
// O vigia dos presos (doc §90, a C1): quem quer andar e não sai de perto (VIGIA_PASSO) por VIGIA_T segue a seta da
// própria célula; por VIGIA_CAVA, cava e sai adiante (FUGA_PASSOS células pelo campo) ou, sem caminho onde está, na
// célula com caminho mais perto (até FUGA_BUSCA).
constexpr float VIGIA_PASSO = 2.5f;
constexpr float VIGIA_T = 4.0f;
constexpr float VIGIA_CAVA = 12.0f;
constexpr float VIGIA_SEGUE = 4.0f;
constexpr int VIGIA_FILA = 6; // um muro a até tantas células adiante (ou o alvo a até o dobro): é fila, não preso
constexpr int FUGA_PASSOS = 8;
constexpr float FUGA_BUSCA = 80.0f;
constexpr float FUGA_MIN = 1.5f; // s embaixo da terra, no mínimo
constexpr float RETA_CONCORDA = 0.2f; // quem investe só puxa para a reta se ela e o campo concordam
// A vespa-bomba: espera com a onda; investindo, escolhe o prédio mais perto (o muro conta três vezes mais longe),
// voa alto até perto dele e mergulha. Chegando, ou morrendo de qualquer jeito, estoura.
constexpr float BOMBA_ALTURA = 9.0f;
constexpr float BOMBA_MERGULHO = 16.0f; // a essa distância do alvo (no plano), mergulha
constexpr float BOMBA_ACERTO = 2.2f; // chegou ao alvo (além do raio dela)
constexpr float BOMBA_RAIO = 4.5f;
constexpr float BOMBA_DANO_ESTR = 150.0f; // em cada estrutura (a torre leve tem 300; o muro, 400)
constexpr float BOMBA_DANO = 30.0f; // na presa, no meio (a metade na borda); o robô tem 120
// A matriz: com a onda parada ou investindo (ou com uma presa perto), solta crias por baixo do saco. As crias são
// rastejadores menores e mais fracos. O tiro nas costas (no saco) dobra o dano e mata uma cria de dentro.
constexpr int MATRIZ_CRIAS = 18;
constexpr int MATRIZ_LEVA = 3;
constexpr float MATRIZ_INTERVALO = 7.0f;
constexpr float CRIA_ESC = 0.5f;
constexpr float CRIA_VIDA = 0.5f;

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

} // namespace

Enxame::Enxame() {
	// Doc §28: poucos e fortes. Vida em tiros de pistola; velocidade em m/s; mordida, o dano de cada golpe no
	// robô (que tem 120 de vida). O raio, a escala e a altura do meio do corpo vêm do esqueleto (definir_corpo);
	// os daqui valem para os testes sem corpo.
	// { vida, vel, raio, escala, mordida, voa, salta }
	especies_[CORREDOR] = { 8.0f, 7.0f, 0.72f, 1.0f, 6.0f, false, false }; // o guerreiro: foices, a massa
	especies_[CORREDOR].centro = 1.0f;
	especies_[CORREDOR].vagas = 3;
	especies_[CORREDOR].cerco = 4.5f;
	especies_[SALTADOR] = { 4.0f, 8.5f, 0.5f, 1.0f, 2.5f, false, true }; // bote, gruda, pula muro, flanqueia
	especies_[SALTADOR].centro = 0.6f;
	especies_[SALTADOR].flanco = 1.6f;
	especies_[SALTADOR].caca = 1.3f;
	especies_[ZUMBIDOR] = { 2.5f, 11.0f, 0.5f, 1.1f, 4.0f, true, false }; // voa: roda, mergulha, sobe
	especies_[ZUMBIDOR].centro = 0.0f;
	// Estágio 2. O couraçado: blindado na frente, fraco atrás, abre brecha no muro. O cuspidor: fica longe e
	// cospe ácido na presa ou no muro.
	especies_[COURACADO] = { 40.0f, 3.8f, 1.09f, 1.15f, 10.0f, false, false };
	especies_[COURACADO].centro = 0.83f;
	especies_[COURACADO].frente = 0.25f;
	especies_[COURACADO].costas = 1.5f;
	especies_[COURACADO].estr = 3.0f;
	especies_[COURACADO].biomassa = 3.0f;
	especies_[COURACADO].vagas = 2;
	especies_[COURACADO].alcance = 0.8f;
	especies_[COURACADO].cerco = 4.5f;
	especies_[COURACADO].flanco = 0.6f;
	especies_[CUSPIDOR] = { 10.0f, 5.0f, 0.62f, 1.0f, 3.0f, false, false };
	especies_[CUSPIDOR].centro = 1.05f;
	especies_[CUSPIDOR].cospe = true;
	especies_[CUSPIDOR].biomassa = 2.0f;
	especies_[CUSPIDOR].caca = 1.2f;
	// Os comuns da §29. O rastejador: fraco e rápido, vem em matilha e cerca de perto (quatro mordem de cada vez).
	// O ferrão: a cauda pica de mais longe (o `alcance`), então para antes e cerca mais aberto.
	especies_[RASTEJADOR] = { 3.0f, 9.5f, 0.41f, 0.9f, 3.0f, false, false };
	especies_[RASTEJADOR].centro = 0.32f;
	especies_[RASTEJADOR].vagas = 4;
	especies_[RASTEJADOR].alcance = 0.35f;
	especies_[RASTEJADOR].cerco = 2.5f;
	especies_[RASTEJADOR].flanco = 1.3f;
	especies_[RASTEJADOR].biomassa = 0.5f;
	especies_[FERRAO] = { 10.0f, 6.0f, 0.68f, 1.05f, 7.0f, false, false };
	especies_[FERRAO].centro = 0.82f;
	especies_[FERRAO].vagas = 2;
	especies_[FERRAO].alcance = 1.0f;
	especies_[FERRAO].cerco = 5.0f;
	especies_[FERRAO].biomassa = 1.5f;
	// O estágio 3 (doc §76). O escavador: a vida e a velocidade do corredor (§12.1), baixo, com as pás.
	especies_[ESCAVADOR] = { 8.0f, 7.0f, 0.75f, 1.0f, 6.0f, false, false };
	especies_[ESCAVADOR].centro = 0.6f;
	especies_[ESCAVADOR].vagas = 2;
	especies_[ESCAVADOR].alcance = 0.7f;
	especies_[ESCAVADOR].cerco = 4.0f;
	especies_[ESCAVADOR].biomassa = 1.5f;
	especies_[ESCAVADOR].cava = true;
	// A vespa-bomba: 1,5 vez a vida e 1,2 vez a velocidade do corredor; não morde, estoura.
	especies_[BOMBARDEIRO] = { 12.0f, 8.5f, 0.75f, 1.25f, 0.0f, true, false };
	especies_[BOMBARDEIRO].centro = 0.0f;
	especies_[BOMBARDEIRO].biomassa = 1.5f;
	especies_[BOMBARDEIRO].bomba = true;
	// A matriz (a elite): 25 vezes a vida do corredor e 0,4 da velocidade; a frente dura, o saco fraco.
	especies_[MATRIZ] = { 200.0f, 2.8f, 1.6f, 1.9f, 18.0f, false, false };
	especies_[MATRIZ].centro = 1.9f;
	especies_[MATRIZ].vagas = 1;
	especies_[MATRIZ].alcance = 1.6f;
	especies_[MATRIZ].cerco = 6.0f;
	especies_[MATRIZ].flanco = 0.3f;
	especies_[MATRIZ].estr = 3.0f;
	especies_[MATRIZ].biomassa = 12.0f;
	especies_[MATRIZ].frente = 0.7f;
	especies_[MATRIZ].costas = 2.0f;
	especies_[MATRIZ].matriz = true;
}

Enxame::~Enxame() {
	if (WorkerThreadPool::get_singleton() != nullptr) {
		esperar_campo(false);
	}
}

// ------------------------------------------------------------------ montagem

void Enxame::configurar(int max_insetos, int max_carcacas) {
	max_ = std::max(1, max_insetos);
	cap_carc_ = std::max(0, max_carcacas);
	for (auto *v : { &px_, &py_, &pz_, &ox_, &oy_, &oz_, &vx_, &vy_, &vz_, &head_, &ohead_, &fase_, &ofase_, &vida_, &golpe_, &mord_, &tom_, &esc_, &t_est_, &espera_, &offx_, &offy_, &offz_, &lado_, &pend_, &recuo_, &bate_, &vig_x_, &vig_z_, &vig_t_, &segue_ }) {
		v->assign(max_, 0.0f);
	}
	for (auto *v : { &esp_, &vivo_, &est_, &presa_, &modo_, &atac_, &golpes_, &voo_, &fuga_, &aviso_, &armado_ }) {
		v->assign(max_, 0);
	}
	onda_.assign(max_, -1);
	casa_.assign(max_, -1);
	tun_.assign(max_, -1);
	alvo_e_.assign(max_, -1);
	crias_.assign(max_, 0);
	elite_.assign(max_, 0);
	estoura_.assign(max_, 0);
	mord_cel_.assign(max_, -1);
	hord_.assign(max_, 0);
	hcel_.assign(max_, 0);
	carc_.assign(cap_carc_, Carcaca{ 0, 0, 0, 0, 0, 0, 1e9f, 0 });
	// o estado do desenho (os pés e a animação)
	for (auto *v : { &pe_, &pde_, &ppara_ }) {
		v->assign(size_t(max_) * PERNAS_MAX * 3, 0.0f);
	}
	pt_.assign(size_t(max_) * PERNAS_MAX, -1.0f);
	pok_.assign(max_, 0);
	for (auto *v : { &an_y_, &an_pit_, &an_rol_, &an_erg_, &an_olhar_, &an_bate_, &an_boca_, &an_dobra_ }) {
		v->assign(max_, 0.0f);
	}
	n_ = vivos_ = 0;
	carc_prox_ = carc_ativas_ = 0;
	ondas_.clear();
	onda_atual_ = -1;
	tuneis_.clear();
	eventos_.clear();
}

void Enxame::definir_chao(float origem_x, float origem_z, float passo, int nx, int nz, const PackedFloat32Array &alturas) {
	ERR_FAIL_COND_MSG(nx <= 1 || nz <= 1 || passo <= 0.0f, "Enxame: grade do chão inválida");
	ERR_FAIL_COND_MSG(alturas.size() != nx * nz, "Enxame: alturas precisam ter nx * nz valores");
	esperar_campo(false); // a thread do campo lê a grade
	campo_ok_ = false;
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

// Um campo de caça novo (doc §73), feito na hora: a onda que o usa sai já com ele. Devolve o número do campo (de 1
// em diante), ou 0 sem alvo.
int Enxame::novo_campo(const PackedVector3Array &alvos, const Vector3 &centro, float raio) {
	if (alvos.is_empty() || gnx_ == 0) {
		return 0;
	}
	esperar_campo(true); // a tarefa ao lado lê a lista dos campos
	int k = -1;
	for (int q = 0; q < int(cacas_.size()); q++) {
		if (!cacas_[q].ativo) {
			k = q;
			break;
		}
	}
	if (k < 0) {
		cacas_.emplace_back();
		k = int(cacas_.size()) - 1;
	}
	Caca &c = cacas_[k];
	c.alvos.assign(alvos.ptr(), alvos.ptr() + alvos.size());
	c.centro = centro;
	c.raio = std::max(4.0f, raio);
	c.ativo = true;
	c.na_tarefa = false;
	multiplicadores(mult_b_);
	campo_em(bloq_, estr_, mult_b_, c.alvos, c.dist, c.fdx, c.fdz);
	return k + 1;
}

// Os alvos do campo mudaram (um caiu, ou a sonda andou). Sem nenhum, o campo apaga, e as ondas dele vão para a
// base. O campo novo é feito na tarefa ao lado (relatório §194): até ele chegar, vale o de antes. Antes era feito
// aqui, na hora, e a cada atualização da horda que segue a sonda o quadro esperava o Dijkstra da grade toda. Não
// espera a tarefa: ela lê só as cópias `alvos_b` e escreve só as saídas `_b`, e a lista não muda de tamanho aqui.
void Enxame::definir_campo(int campo, const PackedVector3Array &alvos) {
	if (campo <= 0 || campo > int(cacas_.size())) {
		return;
	}
	Caca &c = cacas_[campo - 1];
	if (alvos.is_empty()) {
		c.ativo = false;
		return;
	}
	c.alvos.assign(alvos.ptr(), alvos.ptr() + alvos.size());
	c.ativo = true;
	cacas_sujas_ = true;
}

// O fim da horda: os campos de caça apagam (a memória fica, para a próxima).
void Enxame::apagar_campos() {
	esperar_campo(true);
	for (Caca &c : cacas_) {
		c.ativo = false;
	}
}

int Enxame::campo_valido(int campo) const {
	if (campo <= 0 || campo > int(cacas_.size())) {
		return 0;
	}
	const Caca &c = cacas_[campo - 1];
	return c.ativo && !c.dist.empty() ? campo : 0;
}

int Enxame::onda_campo(int onda) const {
	if (onda < 0 || onda >= int(ondas_.size())) {
		return 0;
	}
	return campo_valido(ondas_[onda].campo);
}

// O campo de caça só vale de onde se chega ao alvo dele (doc §90): de um lugar sem caminho até lá (o alvo numa ilha,
// por exemplo), o caçador segue o da base. Dentro do chão fechado (empurrado para a água), segue o da caça.
int Enxame::campo_de(int i) const {
	const int o = onda_[i];
	if (o < 0 || o >= int(ondas_.size())) {
		return 0;
	}
	const int cp = campo_valido(ondas_[o].campo);
	if (cp > 0) {
		const int c = celula(ox_[i], oz_[i]);
		if (c >= 0 && !bloq_[c] && !std::isfinite(cacas_[cp - 1].dist[c])) {
			return 0;
		}
	}
	return cp;
}

Vector3 Enxame::centro_de(int campo) const {
	if (campo > 0) {
		return cacas_[campo - 1].centro;
	}
	return alvos_.empty() ? Vector3() : alvos_[0];
}

Vector3 Enxame::alvo_perto(int campo, float x, float z) const {
	if (campo <= 0) {
		return alvos_.empty() ? Vector3() : alvos_[0];
	}
	const Caca &c = cacas_[campo - 1];
	Vector3 m = c.centro;
	float d = 1e30f;
	for (const Vector3 &a : c.alvos) {
		const float q = (a.x - x) * (a.x - x) + (a.z - z) * (a.z - z);
		if (q < d) {
			d = q;
			m = a;
		}
	}
	return m;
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
	presas_[0] = { pos, robo_raio_, no_ar, true };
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
// posição daqui, sem atraso. Cada byte de `no_ar` é um jeito: o bit 1 é "no ar" (só quem voa alcança) e o bit 2 é
// "ninguém gruda" (o drone da sonda, doc §150: o saltador morde de baixo, como os outros).
void Enxame::definir_presas(const PackedVector3Array &posicoes, const PackedFloat32Array &raios, const PackedByteArray &no_ar) {
	const int n = std::min(int(posicoes.size()), PRESAS_MAX);
	for (int k = 0; k < n; k++) {
		const int jeito = k < no_ar.size() ? int(no_ar[k]) : 0;
		presas_[k].pos = posicoes[k];
		presas_[k].raio = k < raios.size() ? raios[k] : 0.45f;
		presas_[k].ar = (jeito & 1) != 0;
		presas_[k].gruda = (jeito & 2) == 0;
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
		s.vida -= especies_[esp_[i]].mordida * forca(i) * especies_[esp_[i]].estr * MORDIDA_ESTR * dt;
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
	Ordem o{ quantidade, centro, raio, std::clamp(especie, 0, ESPECIES - 1) };
	fila_.push_back(o);
}

// Uma onda nova, vinda de `de`: os `soltar_frente` seguintes entram nela.
int Enxame::nova_onda(const Vector3 &de, int campo) {
	Onda o;
	o.de = de;
	o.campo = campo_valido(campo);
	const Vector3 c = centro_de(o.campo);
	o.ang = std::atan2(de.x - c.x, de.z - c.z);
	ondas_.push_back(o);
	onda_atual_ = int(ondas_.size()) - 1;
	return onda_atual_;
}

// A frente da onda: `quantidade` insetos espalhados de -largura/2 a +largura/2 na direção `lateral`, a partir de
// `centro`, e até `fundo` para trás (para longe da base). O lugar de cada um na frente decide para que lado do
// arco de espera ele vai: a onda chega e abre em volta da base.
void Enxame::soltar_frente(int quantidade, const Vector3 &centro, const Vector3 &lateral, float largura, float fundo, int especie) {
	if (quantidade <= 0) {
		return;
	}
	Ordem o{ quantidade, centro, 0.0f, std::clamp(especie, 0, ESPECIES - 1) };
	o.onda = onda_atual_;
	Vector3 l(lateral.x, 0.0f, lateral.z);
	o.lateral = l.length_squared() > 1e-6f ? l.normalized() : Vector3(1.0f, 0.0f, 0.0f);
	o.largura = std::max(0.0f, largura);
	o.fundo = std::max(0.0f, fundo);
	fila_.push_back(o);
}

// A onda saindo de um ninho (doc §37): de um ponto (a boca), `por_segundo` de cada vez, como quem sai de um buraco.
// O lado de cada um no arco de espera é sorteado: a onda abre em leque depois de sair.
void Enxame::soltar_ninho(int quantidade, const Vector3 &centro, float raio, int especie, float por_segundo) {
	if (quantidade <= 0) {
		return;
	}
	Ordem o{ quantidade, centro, std::max(0.0f, raio), std::clamp(especie, 0, ESPECIES - 1) };
	o.onda = onda_atual_;
	o.ritmo = std::max(0.0f, por_segundo);
	fila_.push_back(o);
}

// Os guardas de um ninho mexido (doc §37): saem da boca, caçam quem estiver perto (bem mais longe que os outros) e,
// sem ninguém, voltam para perto da casa. Na horda, investem com ela (`guardas_investem`).
void Enxame::soltar_guarda(int quantidade, const Vector3 &centro, float raio, int especie, int casa, float por_segundo) {
	if (quantidade <= 0 || casa < 0 || casa > 30000) {
		return;
	}
	if (int(casas_.size()) <= casa) {
		casas_.resize(casa + 1, centro);
	}
	casas_[casa] = centro;
	Ordem o{ quantidade, centro, std::max(0.0f, raio), std::clamp(especie, 0, ESPECIES - 1) };
	o.casa = casa;
	o.ritmo = std::max(0.0f, por_segundo);
	fila_.push_back(o);
}

void Enxame::guardas_investem() {
	for (int i = 0; i < n_; i++) {
		casa_[i] = -1;
	}
	for (auto &o : fila_) {
		o.casa = -1;
	}
}

int Enxame::guardas(int casa) const {
	int t = 0;
	for (int i = 0; i < n_; i++) {
		if (vivo_[i] && casa_[i] == casa) {
			t++;
		}
	}
	for (const auto &o : fila_) {
		if (o.casa == casa) {
			t += o.resta;
		}
	}
	return t;
}

int Enxame::onda_estado(int onda) const {
	if (onda < 0 || onda >= int(ondas_.size())) {
		return -1;
	}
	const Onda &o = ondas_[onda];
	if (o.investe) {
		return 2;
	}
	return o.t_chegou >= 0.0f ? 1 : 0;
}

// A onda investe agora (-1: todas).
void Enxame::investir(int onda) {
	for (int k = 0; k < int(ondas_.size()); k++) {
		if (onda < 0 || k == onda) {
			ondas_[k].investe = true;
		}
	}
}

void Enxame::definir_espera(float distancia, float tempo_max) {
	espera_dist_ = std::max(0.0f, distancia);
	espera_max_ = std::max(0.0f, tempo_max);
}

int Enxame::esperando() const {
	int t = 0;
	for (int i = 0; i < n_; i++) {
		if (vivo_[i] && modo_[i] == ESPERA) {
			t++;
		}
	}
	return t;
}

int Enxame::atacantes(int presa) const {
	if (presa < 0 || presa >= PRESAS_MAX) {
		return 0;
	}
	return atac_n_[presa];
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
	mortes_.clear();
	dano_alvo_ = 0.0f;
	saltos_muro_ = 0;
	ondas_.clear();
	onda_atual_ = -1;
	casas_.clear();
	tuneis_.clear();
	eventos_.clear();
	apagar_campos();
	for (int p = 0; p < PRESAS_MAX; p++) {
		atac_n_[p] = 0;
	}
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
		if (est_[i] == CAVA || est_[i] == TUNEL) {
			tirar(i); // o escavador embaixo da terra volta por baixo (doc §76)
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
	amostrar_em(0, x, z, dx, dz);
}

// O rumo do campo `campo` em (x, z): o da base (0) ou um de caça (doc §73).
void Enxame::amostrar_em(int campo, float x, float z, float &dx, float &dz) const {
	const std::vector<float> &fdx_ = campo > 0 ? cacas_[campo - 1].fdx : this->fdx_;
	const std::vector<float> &fdz_ = campo > 0 ? cacas_[campo - 1].fdz : this->fdz_;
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
	multiplicadores(mult_b_);
	campo_em(bloq_, estr_, mult_b_, alvos_, dist_, fdx_, fdz_);
	for (Caca &k : cacas_) {
		if (k.ativo) {
			campo_em(bloq_, estr_, mult_b_, k.alvos, k.dist, k.fdx, k.fdz);
		}
	}
	campo_sujo_ = false;
	cacas_sujas_ = false;
	campo_ok_ = true;
	ms_campo_ = float(agora_ms() - t0);
}

// Copia o que o Dijkstra lê e manda refazer o campo numa thread; ele entra no começo do próximo passo.
void Enxame::lancar_campo() {
	bloq_b_ = bloq_;
	estr_b_ = estr_;
	alvos_b_ = alvos_;
	for (Caca &k : cacas_) {
		k.na_tarefa = k.ativo;
		if (k.ativo) {
			k.alvos_b = k.alvos;
		}
	}
	multiplicadores(mult_b_);
	campo_sujo_ = false;
	cacas_sujas_ = false;
	vida_mudou_ = false;
	campo_t_ = 0.0f;
	campo_tarefa_ = WorkerThreadPool::get_singleton()->add_task(callable_mp(this, &Enxame::campo_ao_lado), true, "enxame: campo");
}

// O custo de atravessar cada estrutura, pela vida dela.
void Enxame::multiplicadores(std::vector<float> &mult) const {
	mult.assign(estruturas_.size(), 1.0f);
	for (size_t e = 0; e < estruturas_.size(); e++) {
		if (estruturas_[e].viva) {
			mult[e] = std::min(250.0f, 1.0f + estruturas_[e].vida / CUSTO_VIDA);
		}
	}
}

// Roda numa thread do pool (doc §31): só lê as cópias `_b_` e a grade, só escreve nas saídas `_b_`.
void Enxame::campo_ao_lado() {
	const double t0 = agora_ms();
	campo_em(bloq_b_, estr_b_, mult_b_, alvos_b_, dist_b_, fdx_b_, fdz_b_);
	for (Caca &k : cacas_) {
		if (k.na_tarefa) {
			campo_em(bloq_b_, estr_b_, mult_b_, k.alvos_b, k.dist_b, k.fdx_b, k.fdz_b);
		}
	}
	ms_campo_b_ = float(agora_ms() - t0);
}

// Espera o campo da thread, se houver; com `usar`, ele passa a valer.
void Enxame::esperar_campo(bool usar) {
	if (campo_tarefa_ < 0) {
		return;
	}
	WorkerThreadPool::get_singleton()->wait_for_task_completion(campo_tarefa_);
	campo_tarefa_ = -1;
	if (usar) {
		dist_.swap(dist_b_);
		fdx_.swap(fdx_b_);
		fdz_.swap(fdz_b_);
		ms_campo_ = ms_campo_b_;
		campo_ok_ = true;
	}
	for (Caca &k : cacas_) {
		if (usar && k.na_tarefa && k.ativo) {
			k.dist.swap(k.dist_b);
			k.fdx.swap(k.fdx_b);
			k.fdz.swap(k.fdz_b);
		}
		k.na_tarefa = false;
	}
}

void Enxame::campo_em(const std::vector<uint8_t> &bloq, const std::vector<int> &estr, const std::vector<float> &mult,
		const std::vector<Vector3> &alvos, std::vector<float> &dist, std::vector<float> &fdx, std::vector<float> &fdz) const {
	const int total = gnx_ * gnz_;
	dist.assign(total, SEM_CAMINHO);
	fdx.resize(total);
	fdz.resize(total);
	using Par = std::pair<float, int>;
	std::priority_queue<Par, std::vector<Par>, std::greater<Par>> fila;
	for (const Vector3 &a : alvos) {
		const int c = celula(a.x, a.z);
		if (c >= 0 && !bloq[c]) {
			dist[c] = 0.0f;
			fila.push({ 0.0f, c });
		}
	}
	auto quina = [&](int c) { return bloq[c] != 0 || estr[c] >= 0; };
	static const int DX[8] = { 1, -1, 0, 0, 1, 1, -1, -1 };
	static const int DZ[8] = { 0, 0, 1, -1, 1, -1, 1, -1 };
	static const float DC[8] = { 1, 1, 1, 1, 1.41421356f, 1.41421356f, 1.41421356f, 1.41421356f };
	while (!fila.empty()) {
		const auto [d, c] = fila.top();
		fila.pop();
		if (d > dist[c]) {
			continue;
		}
		const int cx = c % gnx_, cz = c / gnx_;
		for (int k = 0; k < 8; k++) {
			const int nx = cx + DX[k], nz = cz + DZ[k];
			if (nx < 0 || nz < 0 || nx >= gnx_ || nz >= gnz_) {
				continue;
			}
			const int n = nz * gnx_ + nx;
			if (bloq[n]) {
				continue;
			}
			if (k >= 4 && (quina(cz * gnx_ + nx) || quina(nz * gnx_ + cx))) {
				continue;
			}
			const float ladeira = std::fabs(alt_[n] - alt_[c]) / gp_;
			const float m = estr[n] >= 0 ? mult[estr[n]] : 1.0f;
			const float nd = d + DC[k] * (1.0f + 3.0f * ladeira) * m;
			if (nd < dist[n]) {
				dist[n] = nd;
				fila.push({ nd, n });
			}
		}
	}
	for (int c = 0; c < total; c++) {
		fdx[c] = fdz[c] = 0.0f;
		if (bloq[c] || dist[c] == SEM_CAMINHO || dist[c] == 0.0f) {
			continue;
		}
		const int cx = c % gnx_, cz = c / gnx_;
		float melhor = dist[c];
		int mk = -1;
		for (int k = 0; k < 8; k++) {
			const int nx = cx + DX[k], nz = cz + DZ[k];
			if (nx < 0 || nz < 0 || nx >= gnx_ || nz >= gnz_) {
				continue;
			}
			const int n = nz * gnx_ + nx;
			if (bloq[n] || (k >= 4 && (quina(cz * gnx_ + nx) || quina(nz * gnx_ + cx)))) {
				continue;
			}
			if (dist[n] < melhor) {
				melhor = dist[n];
				mk = k;
			}
		}
		if (mk >= 0) {
			const float l = DC[mk];
			fdx[c] = DX[mk] / l;
			fdz[c] = DZ[mk] / l;
		}
	}
	// As células sem caminho (o chão fechado e os bolsos que o campo não alcança) apontam para a célula com caminho
	// mais perto (doc §90, a C1), andando por cima de tudo. Antes ficavam com a direção zero: quem caía ou nascia ali
	// ficava parado.
	std::vector<uint8_t> feito(total, 0);
	for (int c = 0; c < total; c++) {
		feito[c] = (!bloq[c] && dist[c] != SEM_CAMINHO) ? 1 : 0;
	}
	std::vector<int> fila_b;
	for (int c = 0; c < total; c++) {
		if (feito[c]) {
			continue;
		}
		const int cx = c % gnx_, cz = c / gnx_;
		for (int k = 0; k < 8; k++) {
			const int nx = cx + DX[k], nz = cz + DZ[k];
			if (nx < 0 || nz < 0 || nx >= gnx_ || nz >= gnz_ || feito[nz * gnx_ + nx] != 1) {
				continue;
			}
			fdx[c] = DX[k] / DC[k];
			fdz[c] = DZ[k] / DC[k];
			feito[c] = 2;
			fila_b.push_back(c);
			break;
		}
	}
	for (size_t q = 0; q < fila_b.size(); q++) {
		const int c = fila_b[q];
		const int cx = c % gnx_, cz = c / gnx_;
		for (int k = 0; k < 8; k++) {
			const int nx = cx + DX[k], nz = cz + DZ[k];
			if (nx < 0 || nz < 0 || nx >= gnx_ || nz >= gnz_) {
				continue;
			}
			const int n = nz * gnx_ + nx;
			if (feito[n]) {
				continue;
			}
			fdx[n] = -DX[k] / DC[k];
			fdz[n] = -DZ[k] / DC[k];
			feito[n] = 2;
			fila_b.push_back(n);
		}
	}
}

// A célula para onde a seta da célula `c` aponta no campo `campo` (-1: nenhuma, ou fora da grade).
int Enxame::seta(int campo, int c) const {
	const std::vector<float> &fx = campo > 0 ? cacas_[campo - 1].fdx : fdx_;
	const std::vector<float> &fz = campo > 0 ? cacas_[campo - 1].fdz : fdz_;
	if (c < 0 || c >= int(fx.size())) {
		return -1;
	}
	const int sx = fx[c] > 0.3f ? 1 : (fx[c] < -0.3f ? -1 : 0);
	const int sz = fz[c] > 0.3f ? 1 : (fz[c] < -0.3f ? -1 : 0);
	if (sx == 0 && sz == 0) {
		return -1;
	}
	const int nx = c % gnx_ + sx, nz = c / gnx_ + sz;
	if (nx < 0 || nz < 0 || nx >= gnx_ || nz >= gnz_) {
		return -1;
	}
	return nz * gnx_ + nx;
}

// Parado aqui é fila, não preso (doc §90): o alvo está perto ou há uma estrutura logo adiante pelo campo (os da
// frente estão mordendo o muro).
bool Enxame::fila_a_frente(int campo, int c) const {
	const std::vector<float> &dist = campo > 0 ? cacas_[campo - 1].dist : dist_;
	if (c < 0 || c >= int(dist.size()) || !std::isfinite(dist[c])) {
		return false;
	}
	if (dist[c] < float(VIGIA_FILA * 2)) {
		return true;
	}
	for (int k = 0; k < VIGIA_FILA; k++) {
		c = seta(campo, c);
		if (c < 0) {
			return false;
		}
		if (estr_[c] >= 0) {
			return true;
		}
	}
	return false;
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
		if (est_[i] != TUNEL) {
			hini_[c + 1]++;
		}
	}
	for (size_t c = 1; c < hini_.size(); c++) {
		hini_[c] += hini_[c - 1];
	}
	std::vector<int> cursor(hini_.begin(), hini_.end() - 1);
	for (int i = 0; i < n_; i++) {
		if (est_[i] != TUNEL) { // embaixo da terra: fora do hash (não leva tiro e não empurra ninguém, doc §76)
			hord_[cursor[hcel_[i]]++] = i;
		}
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
	// o tranco (doc §110, a H2): pelo dano, em fração da vida da espécie. Um tiro de pistola balança bem um corredor
	// e quase nada um couraçado; o desenho (`enxame_corpo.cpp`) empina e treme o corpo por este valor.
	const float ref = std::max(0.5f, especies_[esp_[i]].vida * (elite_[i] ? ELITE_VIDA : 1.0f));
	golpe_[i] = std::max(golpe_[i], std::clamp(0.5f + 2.0f * dano / ref, 0.5f, 1.0f));
	if (modo_[i] != INVESTE && onda_[i] >= 0 && size_t(onda_[i]) < ondas_.size()) {
		ondas_[onda_[i]].provocada = true; // mexeram com a onda antes da hora: ela investe
	}
	if (vida_[i] > 0.0f) {
		return;
	}
	vivo_[i] = 0;
	vivos_--;
	mortos_++;
	if (especies_[esp_[i]].bomba) {
		explodir(i); // a vespa-bomba estoura de qualquer jeito (doc §76): derrubada perto do muro, fere o muro
	}
	// para a gosma (doc §49): onde e de que espécie; se ninguém lê, a fila não passa de 512 mortes
	if (mortes_.size() < 512 * 4) {
		const float cy = py_[i] + especies_[esp_[i]].centro * esc_[i];
		mortes_.insert(mortes_.end(), { px_[i], cy, pz_[i], float(esp_[i]) });
	}
	if (cap_carc_ > 0) {
		Carcaca &c = carc_[carc_prox_];
		if (c.idade >= carc_vida_) {
			carc_ativas_++;
		}
		// Quem voava, pulava ou estava grudado cai no chão: a carcaça sai de onde o bicho estava e cai (doc §112).
		c = { px_[i], altura(px_[i], pz_[i]), pz_[i], head_[i], esc_[i], tom_[i], 0.0f, esp_[i] };
		nascer_queda(c, i);
		carc_prox_ = (carc_prox_ + 1) % cap_carc_;
	}
}

// A queda (doc §112, a H3): a carcaça sai da altura do bicho com o embalo dele e um pulinho, girando para o lado
// (o que voava cai rodando); a explosão a joga para longe do centro, mais forte perto dele e nos pequenos.
void Enxame::nascer_queda(Carcaca &c, int i) {
	const float s = std::max(0.4f, esc_[i]);
	const float lado = sorte() < 0.5f ? -1.0f : 1.0f;
	c.ay = py_[i];
	c.vx = vx_[i] * 0.6f;
	c.vz = vz_[i] * 0.6f;
	c.vy = voo_[i] ? 0.0f : 1.8f;
	c.rol = 0.0f;
	c.w_rol = lado * (5.0f + 3.0f * sorte());
	c.w_head = voo_[i] ? lado * (6.0f + 4.0f * sorte()) : lado * 1.2f * sorte();
	c.morte = uint8_t(morte_tipo_);
	if (morte_tipo_ == MORTE_ARREMESSO) {
		Vector3 d(px_[i] - morte_de_.x, 0.0f, pz_[i] - morte_de_.z);
		const float l = d.length();
		d = l > 0.05f ? d / l : Vector3(lado, 0.0f, 0.0f);
		const float perto = std::clamp(1.0f - l / (morte_raio_ + 2.0f), 0.3f, 1.0f);
		const float f = std::min(8.0f, morte_forca_ * perto / s);
		c.vx += d.x * f;
		c.vz += d.z * f;
		c.vy += 2.5f + 0.7f * f;
		c.w_rol = lado * (7.0f + 1.2f * f);
		c.w_head = lado * (2.0f + 2.0f * sorte());
	}
	c.pousou = -1.0f;
	c.cai = true;
}

// A carcaça no ar: a gravidade, o giro e um quique baixo; pousada, fica onde caiu.
void Enxame::cair(Carcaca &c, float dt) {
	c.vy -= 18.0f * dt;
	c.x += c.vx * dt;
	c.z += c.vz * dt;
	c.ay += c.vy * dt;
	c.head += c.w_head * dt;
	c.rol += c.w_rol * dt;
	const float chao = altura(c.x, c.z);
	if (c.ay > chao) {
		return;
	}
	c.ay = chao;
	if (c.vy < -5.0f) {
		c.vy *= -0.28f;
		c.vx *= 0.45f;
		c.vz *= 0.45f;
		c.w_rol *= 0.5f;
		c.w_head *= 0.4f;
		return;
	}
	c.cai = false;
	c.y = chao;
	c.pousou = c.idade;
	c.rol = std::remainder(c.rol, 2.0f * PI_F); // volta pela menor volta à pose da carcaça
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
			for (auto *v : { &px_, &py_, &pz_, &ox_, &oy_, &oz_, &vx_, &vy_, &vz_, &head_, &ohead_, &fase_, &ofase_, &vida_, &golpe_, &mord_, &tom_, &esc_, &t_est_, &espera_, &offx_, &offy_, &offz_, &lado_, &pend_, &recuo_, &bate_, &an_y_, &an_pit_, &an_rol_, &an_erg_, &an_olhar_, &an_bate_, &an_boca_, &an_dobra_, &vig_x_, &vig_z_, &vig_t_, &segue_ }) {
				(*v)[w] = (*v)[r];
			}
			for (auto *v : { &esp_, &est_, &presa_, &modo_, &atac_, &golpes_, &voo_, &pok_, &estoura_, &fuga_, &aviso_, &armado_ }) {
				(*v)[w] = (*v)[r];
			}
			onda_[w] = onda_[r];
			casa_[w] = casa_[r];
			tun_[w] = tun_[r];
			alvo_e_[w] = alvo_e_[r];
			crias_[w] = crias_[r];
			elite_[w] = elite_[r];
			const size_t k3 = size_t(PERNAS_MAX) * 3;
			std::memcpy(&pe_[w * k3], &pe_[r * k3], sizeof(float) * k3);
			std::memcpy(&pde_[w * k3], &pde_[r * k3], sizeof(float) * k3);
			std::memcpy(&ppara_[w * k3], &ppara_[r * k3], sizeof(float) * k3);
			std::memcpy(&pt_[w * PERNAS_MAX], &pt_[r * PERNAS_MAX], sizeof(float) * PERNAS_MAX);
			vivo_[w] = 1;
		}
		w++;
	}
	for (int r = w; r < n_; r++) {
		vivo_[r] = 0;
	}
	n_ = w;
}

// Até onde vão as estruturas, a partir do módulo (só as até `BASE_MEDIDA`): o arco de espera fica além disso.
void Enxame::medir_base() {
	if (alvos_.empty()) {
		return;
	}
	const Vector3 c = alvos_[0];
	float r = 6.0f;
	for (const Estrutura &s : estruturas_) {
		if (!s.viva) {
			continue;
		}
		const float mx = gx0_ + float(s.i0 + s.i1 + 1) * 0.5f * gp_ - c.x;
		const float mz = gz0_ + float(s.j0 + s.j1 + 1) * 0.5f * gp_ - c.z;
		if (mx * mx + mz * mz > BASE_MEDIDA * BASE_MEDIDA) {
			continue;
		}
		for (int k = 0; k < 4; k++) {
			const float x = gx0_ + float((k & 1) ? s.i1 + 1 : s.i0) * gp_;
			const float z = gz0_ + float((k & 2) ? s.j1 + 1 : s.j0) * gp_;
			r = std::max(r, std::sqrt((x - c.x) * (x - c.x) + (z - c.z) * (z - c.z)));
		}
	}
	raio_base_ = r;
}

// O andamento das ondas: quantos vivem e quantos esperam; a onda investe com quase todos esperando, com o tempo
// de espera esgotado, cansada de esperar ou provocada.
void Enxame::cuidar_ondas(float dt) {
	const int no = int(ondas_.size());
	if (no == 0) {
		return;
	}
	for (Onda &o : ondas_) {
		o.vivos = o.esperando = 0;
	}
	for (int i = 0; i < n_; i++) {
		const int k = onda_[i];
		if (!vivo_[i] || k < 0 || k >= no) {
			continue;
		}
		ondas_[k].vivos++;
		if (modo_[i] == ESPERA) {
			ondas_[k].esperando++;
		}
	}
	for (const Ordem &f : fila_) {
		if (f.onda >= 0 && f.onda < no) {
			ondas_[f.onda].vivos += f.resta;
		}
	}
	for (Onda &o : ondas_) {
		if (o.investe) {
			continue;
		}
		o.t += dt;
		if (o.esperando > 0 && o.t_chegou < 0.0f) {
			o.t_chegou = o.t;
		}
		if (o.provocada || o.t > ONDA_MAX || (o.vivos > 0 && o.esperando >= ONDA_JUNTA * o.vivos && o.t - o.t_chegou >= ONDA_MIN) || (o.t_chegou >= 0.0f && o.t - o.t_chegou > espera_max_)) {
			o.investe = true;
		}
	}
}

// ------------------------------------------------------------------ simulação

void Enxame::passo(float dt) {
	if (gnx_ == 0 || max_ == 0) {
		return;
	}
	const double t0 = agora_ms();
	campo_t_ += dt;
	if (campo_tarefa_ >= 0 && WorkerThreadPool::get_singleton()->is_task_completed(campo_tarefa_)) {
		// o campo refeito ao lado entra quando a tarefa acaba; até lá vale o de antes (relatório §194: o passo
		// esperava por ela, e na grade maior o quadro travava). Se algo abriu ou fechou nesse meio tempo, ele já
		// nasce um pouco velho, mas é mais novo que o de agora, e o de baixo manda outro
		esperar_campo(true);
	}
	if (campo_sujo_ || cacas_sujas_) {
		// algo abriu ou fechou: a base se mede na hora; o campo, o primeiro na hora (sem ele ninguém sabe para onde
		// ir), os outros numa thread, um de cada vez
		if (campo_sujo_) {
			medir_base();
		}
		if (!campo_ok_) {
			esperar_campo(false);
			calcular_campo();
			campo_t_ = 0.0f;
			vida_mudou_ = false;
			cacas_sujas_ = false;
		} else if (campo_tarefa_ < 0) {
			lancar_campo();
		}
	}
	compactar();

	// Fila de saída: entra quem cabe. Na frente de uma onda, cada um tem o lugar dele (o `lado_`); solto à toa,
	// um lado qualquer.
	int cota = por_passo_;
	const Vector3 base0 = alvos_.empty() ? Vector3() : alvos_[0];
	for (auto &o : fila_) {
		int pode = cota;
		if (o.ritmo > 0.0f) {
			o.acum = std::min(o.acum + o.ritmo * dt, float(o.resta) + 1.0f);
			pode = std::min(cota, int(o.acum));
		}
		const int cota0 = cota;
		// o centro da onda dela: a base ou o alvo da caça (doc §73)
		const Vector3 base = (o.onda >= 0 && o.onda < int(ondas_.size())) ? centro_de(campo_valido(ondas_[o.onda].campo)) : base0;
		while (o.resta > 0 && cota > 0 && cota0 - cota < pode && n_ < max_) {
			float x = o.centro.x, z = o.centro.z, lado = 0.0f;
			for (int tenta = 0; tenta < 6; tenta++) {
				if (o.largura <= 0.0f) {
					break;
				}
				const float u = sorte() * 2.0f - 1.0f;
				Vector3 tras(o.centro.x - base.x, 0.0f, o.centro.z - base.z);
				tras = tras.length_squared() > 1e-6f ? tras.normalized() : Vector3(0.0f, 0.0f, -1.0f);
				const float f = sorte() * o.fundo;
				x = o.centro.x + o.lateral.x * u * o.largura * 0.5f + tras.x * f;
				z = o.centro.z + o.lateral.z * u * o.largura * 0.5f + tras.z * f;
				// o lado no arco: visto da base, onde ele está na frente (as pontas da frente são -1 e +1)
				const float ang = std::atan2(x - base.x, z - base.z);
				const float meio = std::atan2(o.centro.x - base.x, o.centro.z - base.z);
				const float dist = std::max(1.0f, Vector2(o.centro.x - base.x, o.centro.z - base.z).length());
				const float meia = std::max(0.05f, std::atan2(o.largura * 0.5f, dist));
				lado = std::clamp(ang_dif(meio, ang) / meia + (sorte() - 0.5f) * 0.2f, -1.0f, 1.0f);
				if (!bloqueado(x, z)) {
					break; // senão, outro ponto da frente
				}
			}
			if (o.largura <= 0.0f) {
				const float a = sorte() * 2.0f * PI_F;
				const float r = std::sqrt(sorte()) * o.raio;
				x = o.centro.x + std::cos(a) * r;
				z = o.centro.z + std::sin(a) * r;
				lado = sorte() * 2.0f - 1.0f;
			}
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
			head_[i] = ohead_[i] = std::atan2(base.x - x, base.z - z) + (sorte() - 0.5f) * 0.6f;
			fase_[i] = ofase_[i] = sorte();
			esp_[i] = uint8_t(o.esp);
			vida_[i] = e.vida * o.vida_k;
			golpe_[i] = 0.0f;
			mord_[i] = sorte() * INTERVALO_GOLPE;
			tom_[i] = sorte();
			esc_[i] = (o.esc > 0.0f ? o.esc : 1.0f) * (0.92f + 0.16f * sorte());
			est_[i] = ANDA;
			t_est_[i] = 0.0f;
			espera_[i] = sorte() * BOTE_ESPERA;
			presa_[i] = 0;
			offx_[i] = offy_[i] = offz_[i] = 0.0f;
			mord_cel_[i] = -1;
			lado_[i] = lado;
			onda_[i] = int16_t(o.onda);
			casa_[i] = int16_t(o.casa);
			modo_[i] = o.onda >= 0 ? CHEGA : INVESTE;
			atac_[i] = golpes_[i] = voo_[i] = 0;
			pend_[i] = recuo_[i] = bate_[i] = 0.0f;
			pok_[i] = 0;
			an_erg_[i] = an_bate_[i] = an_olhar_[i] = an_boca_[i] = an_dobra_[i] = 0.0f;
			tun_[i] = -1;
			alvo_e_[i] = -1;
			crias_[i] = int16_t(e.matriz ? MATRIZ_CRIAS : 0);
			// a elite (doc §78): só dos comuns da horda (nem a matriz, nem as crias, nem os da casa); o sorteio só
			// corre com elites ligadas, para não mudar a sequência dos outros
			elite_[i] = 0;
			if (elite_frac_ > 0.0f && o.onda >= 0 && o.vida_k >= 1.0f && !e.matriz && sorte() < elite_frac_) {
				elite_[i] = 1;
				vida_[i] *= ELITE_VIDA;
				esc_[i] *= ELITE_ESC;
			}
			estoura_[i] = 0;
			vig_x_[i] = x;
			vig_z_[i] = z;
			vig_t_[i] = segue_[i] = 0.0f;
			fuga_[i] = 0;
			aviso_[i] = armado_[i] = 0;
			vivo_[i] = 1;
			vivos_++;
			o.resta--;
			cota--;
		}
		if (o.ritmo > 0.0f) {
			o.acum -= float(cota0 - cota);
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
	for (int p = 0; p < PRESAS_MAX; p++) {
		atac_n_[p] = 0;
	}
	for (int i = 0; i < n_; i++) {
		if (vivo_[i] && est_[i] == PRESO && presa_[i] < PRESAS_MAX) {
			presos_n_[presa_[i]]++;
		}
		// quem tem a vez de atacar uma presa (os outros cercam)
		if (vivo_[i] && atac_[i] && presa_[i] < PRESAS_MAX) {
			atac_n_[presa_[i]]++;
		}
	}
	cuidar_ondas(dt);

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
	// os avisos de som que as threads marcaram (doc §116) viram eventos aqui, na thread principal
	for (int i = 0; i < n_; i++) {
		if (aviso_[i]) {
			if (vivo_[i]) {
				evento(px_[i], py_[i] + 0.8f, pz_[i], aviso_[i]);
			}
			aviso_[i] = 0;
		}
	}
	// o estágio 3 (doc §76): o túnel, o estouro e as crias mexem em estruturas e na fila, então ficam aqui
	cuidar_tuneis(dt);
	cuidar_fugas(dt);
	cuidar_bombas();
	cuidar_matrizes();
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
			if (c.cai) {
				cair(c, dt);
			}
			if (c.idade >= carc_vida_) {
				carc_ativas_--;
			}
		}
	}
	// Com a vida das estruturas mudando, o campo se refaz numa thread enquanto o resto do quadro roda, e entra no
	// começo do próximo passo, na mesma hora em que seria refeito aqui (doc §31).
	if (!campo_sujo_ && vida_mudou_ && campo_tarefa_ < 0 && campo_t_ + dt >= CAMPO_INTERVALO) {
		lancar_campo();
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
		const float x = ox_[i], y = oy_[i], z = oz_[i];
		mord_[i] = std::max(0.0f, mord_[i] - dt);
		golpe_[i] = std::max(0.0f, golpe_[i] - dt * 4.0f);
		espera_[i] = std::max(0.0f, espera_[i] - dt);
		t_est_[i] += dt;
		if (est_[i] == CAVA || est_[i] == TUNEL || est_[i] == SAI) {
			continue; // o escavador no túnel anda na thread principal (cuidar_tuneis, doc §76)
		}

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
					dano_presa[p] += e.mordida * forca(i);
					bate_[i] = 1.0f;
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

		// ---- pulando o muro ----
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

		if (onda_[i] >= 0 && modo_[i] != INVESTE && size_t(onda_[i]) < ondas_.size() && ondas_[onda_[i]].investe) {
			modo_[i] = INVESTE;
		}
		if (e.voa) {
			mover_voo(i, dt, dano_presa, dano_alvo);
		} else {
			mover_chao(i, dt, dano_presa, dano_alvo, saltos, pedidos);
		}
	}
	dano_alvo_lote_[lote] = dano_alvo;
	saltos_lote_[lote] = saltos;
}

// O ponto do inseto no arco de espera: do lado de onde a onda veio, aberto para os lados pelo `lado_` dele,
// a `espera_dist_` além do raio da base (fora do alcance das torres do muro).
void Enxame::ponto_espera(int i, float &x, float &z) const {
	const Onda &o = ondas_[onda_[i]];
	const int cp = campo_de(i);
	const Vector3 c = cp > 0 ? cacas_[cp - 1].centro : (alvos_.empty() ? o.de : alvos_[0]);
	const float ang = o.ang + lado_[i] * 0.95f * especies_[esp_[i]].flanco;
	const float r = (cp > 0 ? cacas_[cp - 1].raio : raio_base_) + espera_dist_ + (tom_[i] - 0.5f) * 9.0f;
	x = c.x + std::sin(ang) * r;
	z = c.z + std::cos(ang) * r;
}

// Os vizinhos: `sx, sz` empurram para fora de quem encosta; `lado` diz para que lado desviar de quem está na
// frente, no caminho (dx, dz). Desviar em vez de esperar atrás é o que desfaz a fila: a multidão se espalha.
void Enxame::separar(int i, float x, float z, float raio, float dx, float dz, float &sx, float &sz, float &lado) const {
	sx = sz = lado = 0.0f;
	int vistos = 0;
	const int hc = hcel_[i];
	const int hi = hc % hnx_, hj = hc / hnx_;
	const bool anda = dx != 0.0f || dz != 0.0f;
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
				if (d2 >= soma * soma * 6.0f) {
					continue;
				}
				vistos++;
				if (d2 < soma * soma) {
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
				if (anda) {
					const float frente = -ox * dx - oz * dz;
					if (frente > 0.0f && frente < soma * 2.2f) {
						const float lat = -ox * (-dz) - oz * dx; // de que lado do caminho ele está: (-dz, dx) é o positivo
						if (std::fabs(lat) < soma * 1.1f) {
							const float w = 1.0f - frente / (soma * 2.2f);
							const float sinal = lat > 0.05f ? -1.0f : (lat < -0.05f ? 1.0f : (lado_[i] >= 0.0f ? 1.0f : -1.0f));
							lado += sinal * w;
						}
					}
				}
			}
		}
	}
	lado = std::clamp(lado, -1.3f, 1.3f);
}

void Enxame::mover_chao(int i, float dt, float *dano_presa, float &dano_alvo, int &saltos, std::vector<Cuspe> &pedidos) {
	const Especie &e = especies_[esp_[i]];
	const float raio = e.raio * esc_[i];
	const float vel = e.vel * (0.85f + 0.3f * tom_[i]);
	const float x = ox_[i], y = oy_[i], z = oz_[i];
	const float acel = std::min(1.0f, 6.0f * dt);
	const float vira = std::min(1.0f, 7.0f * dt);
	float dx = 0.0f, dz = 0.0f; // para onde quer ir
	float quer = vel;
	bool parado = false;
	float fx = 0.0f, fz = 0.0f; // para onde olhar (0: o rumo do passo)
	int alvo_p = -1;
	segue_[i] = std::max(0.0f, segue_[i] - dt);

	// ---- o bote do saltador: rápido, num arco, até a presa; encostando, gruda (se houver vaga) ----
	if (est_[i] == BOTE) {
		const int p = presa_[i];
		const float f = std::min(1.0f, t_est_[i] / BOTE_TEMPO);
		if (p < n_presas_) {
			const Presa &pr = presas_[p];
			const float rx = pr.pos.x - x, rz = pr.pos.z - z;
			const float dh = std::sqrt(rx * rx + rz * rz);
			if (dh <= raio + pr.raio + 0.35f && std::fabs(y - pr.pos.y) < 1.8f) {
				if (pr.gruda && presos_n_[p] < PRESOS_MAX) {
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
					return;
				}
				// Sem vaga: uma mordida só, e acaba o bote.
				dano_presa[p] += e.mordida * forca(i);
				bate_[i] = 1.0f;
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
			return;
		}
	}

	// ---- o golpe armado: cai agora, se a presa ainda estiver ao alcance (dá para esquivar) ----
	if (pend_[i] > 0.0f) {
		pend_[i] -= dt;
		if (pend_[i] <= 0.0f) {
			const int p = presa_[i];
			if (p < n_presas_ && !presas_[p].ar) {
				const float rx = presas_[p].pos.x - x, rz = presas_[p].pos.z - z;
				const float lim = raio + presas_[p].raio + e.alcance + 0.45f;
				if (rx * rx + rz * rz <= lim * lim) {
					dano_presa[p] += e.mordida * forca(i);
				}
			}
			golpes_[i]++;
			if (golpes_[i] >= 2) {
				// deu a vez: recua um pouco e volta para a roda
				atac_[i] = 0;
				golpes_[i] = 0;
				recuo_[i] = 1.0f + 1.4f * tom_[i];
			}
		}
	}
	recuo_[i] = std::max(0.0f, recuo_[i] - dt);

	if (est_[i] == RECUA) {
		atac_[i] = 0;
		const float rx = recua_.x - x, rz = recua_.z - z;
		const float l = std::sqrt(rx * rx + rz * rz);
		if (l > 1e-3f) {
			dx = rx / l;
			dz = rz / l;
		}
	} else {
		// ---- uma presa ao alcance ----
		const float caca = casa_[i] >= 0 ? std::max(persegue_ * e.caca, GUARDA_CACA) : persegue_ * e.caca;
		float melhor = caca * caca;
		for (int p = 0; p < n_presas_; p++) {
			const float rx = presas_[p].pos.x - x, rz = presas_[p].pos.z - z;
			float d2 = rx * rx + rz * rz;
			if (atac_[i] && presa_[i] == p) {
				d2 *= 0.5f; // quem tem a vez fica nela
			}
			if (d2 < melhor) {
				melhor = d2;
				alvo_p = p;
			}
		}
		if (alvo_p < 0) {
			atac_[i] = 0;
		} else {
			const Presa &pr = presas_[alvo_p];
			const float rx = pr.pos.x - x, rz = pr.pos.z - z;
			const float d = std::max(1e-3f, std::sqrt(rx * rx + rz * rz));
			fx = rx;
			fz = rz;
			if (e.cospe) {
				// O cuspidor fica longe: recua se chegam perto, para e cospe no alcance, chega mais se está longe.
				if (d < CUSPE_PERTO) {
					dx = -rx / d;
					dz = -rz / d;
					quer = vel * 0.8f;
				} else if (d < CUSPE_ALCANCE) {
					parado = true;
					if (espera_[i] <= 0.0f && !armado_[i]) {
						// o gorgolejo antes do cuspe (doc §116): avisa e cospe CUSPE_AVISO s depois
						armado_[i] = 1;
						aviso_[i] = AVISO_CUSPE;
						espera_[i] = CUSPE_AVISO;
					} else if (espera_[i] <= 0.0f) {
						lancar_cuspe(Vector3(x, y + e.centro * esc_[i] + 0.6f, z), pr.pos + Vector3(0.0f, 0.6f, 0.0f), pedidos);
						espera_[i] = CUSPE_INTERVALO * (0.85f + 0.3f * ruido(i, 7)) - CUSPE_AVISO;
						armado_[i] = 0;
						bate_[i] = 1.0f;
					}
				} else {
					dx = rx / d;
					dz = rz / d;
				}
			} else if (e.salta && espera_[i] <= 0.0f && d < BOTE_ALCANCE && d > 2.0f && !pr.ar && pr.gruda && presos_n_[alvo_p] < PRESOS_MAX) {
				est_[i] = BOTE;
				t_est_[i] = 0.0f;
				presa_[i] = uint8_t(alvo_p);
				vx_[i] = rx / d * vel * BOTE_VEL;
				vz_[i] = rz / d * vel * BOTE_VEL;
				px_[i] = x;
				py_[i] = y;
				pz_[i] = z;
				return;
			} else {
				// A vez de atacar: só `vagas` de cada vez em cima da mesma presa; os outros cercam numa roda.
				bool vez = atac_[i] && presa_[i] == alvo_p;
				if (!vez && recuo_[i] <= 0.0f && atac_n_[alvo_p] < e.vagas) {
					vez = true;
					atac_n_[alvo_p]++; // (o movimento roda numa thread só com menos de 2000 insetos)
					atac_[i] = 1;
					presa_[i] = uint8_t(alvo_p);
					golpes_[i] = 0;
				}
				if (vez) {
					const float lim = raio + pr.raio + e.alcance;
					if (d <= lim) {
						parado = true;
						if (!pr.ar && mord_[i] <= 0.0f && pend_[i] <= 0.0f) {
							pend_[i] = GOLPE_ARMA;
							bate_[i] = 1.0f;
							mord_[i] = INTERVALO_GOLPE * (0.85f + 0.3f * ruido(i, 1));
						}
					} else {
						dx = rx / d;
						dz = rz / d;
					}
				} else {
					atac_[i] = 0;
					const float r_roda = pr.raio + raio + e.cerco + 2.5f * tom_[i] + (recuo_[i] > 0.0f ? 1.5f : 0.0f);
					const float giro = (tom_[i] < 0.5f ? 1.0f : -1.0f) * 0.45f;
					const float ang = std::atan2(x - pr.pos.x, z - pr.pos.z) + giro;
					const float tx = pr.pos.x + std::sin(ang) * r_roda, tz = pr.pos.z + std::cos(ang) * r_roda;
					const float ex = tx - x, ez = tz - z;
					const float el = std::sqrt(ex * ex + ez * ez);
					if (el > 0.4f) {
						dx = ex / el;
						dz = ez / el;
						quer = std::min(vel * (recuo_[i] > 0.0f ? 0.9f : 0.55f), el * 2.0f + 0.5f);
					} else {
						parado = true;
					}
				}
			}
		}
		if (alvo_p < 0 && casa_[i] >= 0 && casa_[i] < int(casas_.size())) {
			// ---- o guarda sem ninguém por perto: volta para a casa e fica rondando a boca ----
			const Vector3 &h = casas_[casa_[i]];
			const float tx = h.x + std::sin(t_est_[i] * 0.3f + tom_[i] * 6.28f) * GUARDA_RODA;
			const float tz = h.z + std::cos(t_est_[i] * 0.23f + tom_[i] * 9.0f) * GUARDA_RODA;
			const float ex = tx - x, ez = tz - z;
			const float el = std::sqrt(ex * ex + ez * ez);
			if (el > 0.6f) {
				dx = ex / el;
				dz = ez / el;
				quer = el > GUARDA_RODA * 2.0f ? vel * 0.7f : std::min(vel * 0.25f, el);
			} else {
				parado = true;
			}
		} else if (alvo_p < 0) {
			if (modo_[i] == CHEGA || modo_[i] == ESPERA) {
				// ---- a onda: vai ao ponto dele no arco e espera ali, de frente para a base ----
				float tx, tz;
				ponto_espera(i, tx, tz);
				if (modo_[i] == ESPERA) {
					tx += std::sin(t_est_[i] * 0.45f + tom_[i] * 6.28f) * 2.5f;
					tz += std::cos(t_est_[i] * 0.33f + tom_[i] * 9.0f) * 2.5f;
					const int cp = campo_de(i);
					if (cp > 0 || !alvos_.empty()) {
						const Vector3 a = centro_de(cp);
						fx = a.x - x;
						fz = a.z - z;
					}
				}
				const float ex = tx - x, ez = tz - z;
				const float el = std::sqrt(ex * ex + ez * ez);
				// chegou ao ponto dele no arco (se o ponto cair numa pedra, o tempo da onda resolve: ela investe)
				if (modo_[i] == CHEGA && el < 4.0f) {
					modo_[i] = ESPERA;
				}
				if (el > 0.5f) {
					dx = ex / el;
					dz = ez / el;
					quer = modo_[i] == ESPERA ? std::min(vel * 0.3f, el) : vel;
				} else {
					parado = true;
				}
				// o caminho reto esbarra em pedra: segue o campo (que contorna) até passar
				if (modo_[i] == CHEGA && bloqueado(x + dx * 2.5f, z + dz * 2.5f)) {
					float cx, cz;
					amostrar_em(campo_de(i), x, z, cx, cz);
					if (cx != 0.0f || cz != 0.0f) {
						dx = cx;
						dz = cz;
					}
				}
			} else {
				// ---- o ataque à base: o campo até o módulo (ou, nos caçadores, até o alvo deles: doc §73) ----
				const int cp = campo_de(i);
				const int c = celula(x, z);
				if (cp == 0 && c >= 0 && dist_[c] < ALVO_PERTO / gp_ && estr_[c] < 0) {
					parado = true;
					if (mord_[i] <= 0.0f) {
						dano_alvo += e.mordida * forca(i);
						bate_[i] = 1.0f;
						mord_[i] = INTERVALO_GOLPE * (0.8f + 0.4f * ruido(i, 2));
					}
				} else {
					// O campo tem só 8 direções e junta todo mundo na mesma linha (a fila). Com o caminho reto
					// livre de pedra, cada um vai mais reto para o módulo, do lado de onde veio; o campo só puxa
					// um pouco (para o ponto fraco). Muro na frente se morde do mesmo jeito. O preso (o vigia, doc
					// §90) segue só a seta da própria célula, sem as vizinhas e sem a reta: ela não corta quina.
					const int sc = segue_[i] > 0.0f ? seta(cp, c) : -1;
					if (sc >= 0) {
						const float ex = gx0_ + (float(sc % gnx_) + 0.5f) * gp_ - x, ez = gz0_ + (float(sc / gnx_) + 0.5f) * gp_ - z;
						const float el = std::sqrt(ex * ex + ez * ez);
						dx = el > 1e-3f ? ex / el : 0.0f;
						dz = el > 1e-3f ? ez / el : 0.0f;
					} else {
						amostrar_em(cp, x, z, dx, dz);
					}
					if (sc < 0 && (cp > 0 || !alvos_.empty())) {
						const Vector3 alvo = alvo_perto(cp, x, z);
						const float ax = alvo.x - x, az = alvo.z - z;
						const float l = std::sqrt(ax * ax + az * az);
						if (l > 1e-3f) {
							const float rx = ax / l, rz = az / l;
							bool livre = true;
							for (int k = 1; k <= 3 && livre; k++) {
								const int c2 = celula(x + rx * gp_ * k, z + rz * gp_ * k);
								livre = c2 >= 0 && !bloq_[c2];
							}
							if (dx == 0.0f && dz == 0.0f) {
								dx = rx;
								dz = rz;
							} else if (livre && rx * dx + rz * dz > RETA_CONCORDA) {
								// só quando a reta e o campo concordam (doc §90): numa baía, o campo manda voltar e
								// dar a volta; misturando os dois, o inseto ia e voltava a uns 6 m da beira, sem fim
								dx = rx * 0.7f + dx * 0.3f;
								dz = rz * 0.7f + dz * 0.3f;
								const float m = std::sqrt(dx * dx + dz * dz);
								if (m > 1e-4f) {
									dx /= m;
									dz /= m;
								}
							}
						}
					}
				}
			}
		}
	}
	// O cuspidor vê uma estrutura no caminho, a até CUSPE_MURO: para e cospe nela.
	if (e.cospe && !parado && alvo_p < 0 && est_[i] == ANDA && modo_[i] == INVESTE && (dx != 0.0f || dz != 0.0f)) {
		for (int k = 1; k <= int(CUSPE_MURO / gp_); k++) {
			const int cs = estrutura_em(x + dx * gp_ * k, z + dz * gp_ * k);
			if (cs < 0) {
				continue;
			}
			parado = true;
			fx = dx;
			fz = dz;
			if (espera_[i] <= 0.0f && !armado_[i]) {
				armado_[i] = 1; // o gorgolejo antes do cuspe (doc §116)
				aviso_[i] = AVISO_CUSPE;
				espera_[i] = CUSPE_AVISO;
			} else if (espera_[i] <= 0.0f) {
				const float cx = gx0_ + (float(cs % gnx_) + 0.5f) * gp_;
				const float cz = gz0_ + (float(cs / gnx_) + 0.5f) * gp_;
				lancar_cuspe(Vector3(x, y + e.centro * esc_[i] + 0.6f, z), Vector3(cx, altura(cx, cz) + 0.8f, cz), pedidos);
				espera_[i] = CUSPE_INTERVALO * (0.85f + 0.3f * ruido(i, 7)) - CUSPE_AVISO;
				armado_[i] = 0;
				bate_[i] = 1.0f;
			}
			break;
		}
	}
	// Uma estrutura logo na frente: morde (ou, sendo saltador com a pilha alta, pula o muro).
	const bool dentro = bloqueado(x, z); // nasceu ou foi empurrado para dentro de algo: deixa sair
	if (!parado && !dentro && (dx != 0.0f || dz != 0.0f)) {
		const float sonda = raio + 0.35f;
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
					return;
				}
			}
			if (est_[i] != RECUA) {
				mord_cel_[i] = cs;
				if (mord_[i] <= 0.0f) {
					bate_[i] = 1.0f;
					mord_[i] = INTERVALO_GOLPE * (0.8f + 0.4f * ruido(i, 2));
				}
			}
			parado = true;
			fx = dx;
			fz = dz;
		}
	}
	if (parado) {
		quer = 0.0f;
	}
	float sx, sz, desvio;
	separar(i, x, z, raio, parado ? 0.0f : dx, parado ? 0.0f : dz, sx, sz, desvio);
	if (!parado && desvio != 0.0f) {
		const float ldx = -dz, ldz = dx;
		dx += ldx * desvio * 0.9f;
		dz += ldz * desvio * 0.9f;
		const float l = std::sqrt(dx * dx + dz * dz);
		if (l > 1e-4f) {
			dx /= l;
			dz /= l;
		}
	}
	float vx = vx_[i] + (dx * quer - vx_[i]) * acel;
	float vz = vz_[i] + (dz * quer - vz_[i]) * acel;
	// Encostado, não empurra quem está na frente: tira a parte da velocidade que vai contra ele (o desvio de
	// lado continua, então a multidão abre em vez de fazer fila).
	const float s2 = sx * sx + sz * sz;
	if (s2 > 1e-8f) {
		const float contra = vx * sx + vz * sz;
		if (contra < 0.0f) {
			vx -= sx * contra / s2;
			vz -= sz * contra / s2;
		}
	}
	float nx = x + vx * dt + sx * 0.4f;
	float nz = z + vz * dt + sz * 0.4f;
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

	// ---- o vigia (doc §90, a C1): quer andar e não sai de perto do lugar ----
	// Mordendo, cercando uma presa, esperando a onda, rondando o ninho ou na fila de um muro (ou do alvo), não conta.
	// Preso chegando ao arco: fica ali (a onda já espera). Investindo: segue a seta da célula e, se nem assim, cava.
	bool vigiar = est_[i] == ANDA && !parado && alvo_p < 0 && casa_[i] < 0 && (modo_[i] == CHEGA || modo_[i] == INVESTE);
	if (vigiar && modo_[i] == INVESTE) {
		vigiar = !fila_a_frente(campo_de(i), celula(nx, nz));
	}
	const float qx = nx - vig_x_[i], qz = nz - vig_z_[i];
	if (!vigiar || qx * qx + qz * qz > VIGIA_PASSO * VIGIA_PASSO) {
		vig_x_[i] = nx;
		vig_z_[i] = nz;
		vig_t_[i] = 0.0f;
	} else {
		vig_t_[i] += dt;
		if (modo_[i] == CHEGA) {
			if (vig_t_[i] >= VIGIA_T) {
				modo_[i] = ESPERA;
				vig_t_[i] = 0.0f;
			}
		} else if (vig_t_[i] >= VIGIA_CAVA) {
			fuga_[i] = 1; // a thread principal acha a saída (cuidar_fugas)
			vig_t_[i] = 0.0f;
		} else if (vig_t_[i] >= VIGIA_T && segue_[i] <= 0.0f) {
			segue_[i] = VIGIA_SEGUE;
		}
	}

	// Rumo: de frente para o que importa (a presa, a base, o muro) quando há; senão, para onde anda.
	const float mx = nx - x, mz = nz - z;
	const float anda = std::sqrt(mx * mx + mz * mz) / dt;
	if ((fx != 0.0f || fz != 0.0f) && (parado || anda < vel * 0.75f)) {
		head_[i] = ohead_[i] + ang_dif(ohead_[i], std::atan2(fx, fz)) * vira;
	} else if (anda > 0.3f) {
		head_[i] = ohead_[i] + ang_dif(ohead_[i], std::atan2(mx, mz)) * vira;
	}
	// Uma passada a cada 1,4 m do tamanho do bicho.
	fase_[i] = ofase_[i] + (anda / (1.4f * e.escala * esc_[i])) * dt;
}

// O zumbidor: roda em volta da presa no alto, mergulha, acerta e sobe de novo (doc §28). Sem presa, vai ao
// módulo.
void Enxame::mover_voo(int i, float dt, float *dano_presa, float &dano_alvo) {
	const Especie &e = especies_[esp_[i]];
	if (e.bomba) {
		mover_bomba(i, dt, dano_alvo);
		return;
	}
	const float raio = e.raio * esc_[i];
	const float vel = e.vel * (0.85f + 0.3f * tom_[i]);
	const float x = ox_[i], y = oy_[i], z = oz_[i];
	const float acel = std::min(1.0f, 3.5f * dt);
	const float vira = std::min(1.0f, 8.0f * dt);
	const float chao = altura(x, z);
	const float balanco = 0.5f * std::sin((t_est_[i] + tom_[i] * 7.0f) * 1.7f);
	float tx = x, tz = z, ty = chao + ALTURA_VOO + balanco;
	float quer = vel;
	int alvo_p = -1;
	if (est_[i] == RECUA) {
		tx = recua_.x;
		tz = recua_.z;
	} else {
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
			const Vector3 meio = pr.pos + Vector3(0.0f, 0.6f, 0.0f);
			const float rx = pr.pos.x - x, rz = pr.pos.z - z;
			const float dh = std::sqrt(rx * rx + rz * rz);
			if (voo_[i] == 0) {
				// roda no alto, uns 8 m em volta, e escolhe a hora de descer
				const float giro = (tom_[i] < 0.5f ? 1.0f : -1.0f) * 0.7f;
				const float ang = std::atan2(x - pr.pos.x, z - pr.pos.z) + giro;
				const float r = 7.0f + 4.0f * tom_[i];
				tx = pr.pos.x + std::sin(ang) * r;
				tz = pr.pos.z + std::cos(ang) * r;
				ty = std::max(chao, pr.pos.y) + 3.5f + balanco;
				quer = vel * 0.75f;
				if (espera_[i] <= 0.0f && dh < 16.0f) {
					voo_[i] = 1;
					t_est_[i] = 0.0f;
				}
			} else if (voo_[i] == 1) {
				// o mergulho
				tx = meio.x;
				tz = meio.z;
				ty = meio.y;
				quer = vel * 1.5f;
				const float dy = y - meio.y;
				const float lim = raio + pr.raio + 0.5f;
				if (dh * dh + dy * dy <= lim * lim) {
					dano_presa[alvo_p] += e.mordida * forca(i);
					bate_[i] = 1.0f;
					voo_[i] = 2;
					t_est_[i] = 0.0f;
				} else if (t_est_[i] > 2.5f) {
					voo_[i] = 2;
					t_est_[i] = 0.0f;
				}
			} else {
				// sobe e se afasta antes de rodar de novo
				const float l = std::max(0.1f, std::sqrt(vx_[i] * vx_[i] + vz_[i] * vz_[i]));
				tx = x + vx_[i] / l * 10.0f;
				tz = z + vz_[i] / l * 10.0f;
				ty = std::max(chao, pr.pos.y) + 6.0f;
				if (t_est_[i] > 1.4f) {
					voo_[i] = 0;
					t_est_[i] = 0.0f;
					espera_[i] = 1.2f + 2.5f * tom_[i];
				}
			}
		} else if (modo_[i] != INVESTE && onda_[i] >= 0 && size_t(onda_[i]) < ondas_.size()) {
			// com a onda: paira sobre o ponto dele no arco
			voo_[i] = 0;
			ponto_espera(i, tx, tz);
			ty = chao + 4.5f + balanco;
			const float ex = tx - x, ez = tz - z;
			if (modo_[i] == CHEGA && ex * ex + ez * ez < 64.0f) {
				modo_[i] = ESPERA;
			}
			quer = modo_[i] == ESPERA ? vel * 0.3f : vel;
		} else if (!alvos_.empty() || campo_de(i) > 0) {
			voo_[i] = 0;
			const int cp = campo_de(i);
			const Vector3 alvo = alvo_perto(cp, x, z);
			tx = alvo.x;
			tz = alvo.z;
			const float rx = tx - x, rz = tz - z;
			if (rx * rx + rz * rz < 36.0f) {
				// em cima do módulo (ou do alvo da caça): desce e morde a estrutura dele (ou o módulo, sem estrutura)
				const int c = estrutura_em(tx, tz);
				if (c >= 0) {
					mord_cel_[i] = c;
				} else if (cp == 0 && mord_[i] <= 0.0f) {
					dano_alvo += e.mordida * forca(i);
					mord_[i] = INTERVALO_GOLPE * (0.8f + 0.4f * ruido(i, 2));
				}
				if (mord_[i] <= 0.0f) {
					bate_[i] = 1.0f;
					mord_[i] = INTERVALO_GOLPE;
				}
				ty = alvo.y + 7.0f + balanco;
				quer = vel * 0.2f;
			}
		}
	}
	float dx = tx - x, dy = ty - y, dz = tz - z;
	const float l = std::sqrt(dx * dx + dy * dy + dz * dz);
	if (l > 1e-3f) {
		dx /= l;
		dy /= l;
		dz /= l;
	}
	quer = std::min(quer, l * 3.0f + 1.0f);
	float vx = vx_[i] + (dx * quer - vx_[i]) * acel;
	float vy = vy_[i] + (dy * quer - vy_[i]) * acel;
	float vz = vz_[i] + (dz * quer - vz_[i]) * acel;
	// separação só entre quem voa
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
				const float soma = (raio + especies_[esp_[o]].raio * esc_[o]) * 1.5f;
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
	const float nx = x + vx * dt + sx * 0.4f;
	const float nz = z + vz * dt + sz * 0.4f;
	const float ny = std::max(altura(nx, nz) + 0.4f, y + vy * dt);
	px_[i] = nx;
	py_[i] = ny;
	pz_[i] = nz;
	vx_[i] = vx;
	vy_[i] = vy;
	vz_[i] = vz;
	if (vx * vx + vz * vz > 0.25f) {
		head_[i] = ohead_[i] + ang_dif(ohead_[i], std::atan2(vx, vz)) * vira;
	} else if (alvo_p >= 0) {
		head_[i] = ohead_[i] + ang_dif(ohead_[i], std::atan2(presas_[alvo_p].pos.x - nx, presas_[alvo_p].pos.z - nz)) * vira;
	}
	fase_[i] = ofase_[i] + 3.0f * dt;
}

// ------------------------------------------------------------------ o estágio 3 (doc §76)

void Enxame::evento(float x, float y, float z, int tipo) {
	if (eventos_.size() < 512 * 4) {
		eventos_.insert(eventos_.end(), { x, y, z, float(tipo) });
	}
}

// A saída do túnel: perto de um prédio de dentro da base (até `BASE_MEDIDA` do módulo), de preferência do lado de
// onde o escavador vem; sem prédio, perto do módulo. O ponto tem de estar livre (com folga para o bicho sair) e ter
// caminho até o módulo. Devolve o índice do túnel novo, ou -1 se não achou lugar.
int Enxame::abrir_tunel(float x, float z, int onda) {
	if (alvos_.empty()) {
		return -1;
	}
	const Vector3 m = alvos_[0];
	const float ang0 = std::atan2(x - m.x, z - m.z);
	std::vector<int> lado, todos;
	for (size_t s = 0; s < estruturas_.size(); s++) {
		const Estrutura &st = estruturas_[s];
		if (!st.viva || st.tipo == PAREDE) {
			continue;
		}
		const float cx = gx0_ + float(st.i0 + st.i1 + 1) * 0.5f * gp_ - m.x;
		const float cz = gz0_ + float(st.j0 + st.j1 + 1) * 0.5f * gp_ - m.z;
		if (cx * cx + cz * cz > BASE_MEDIDA * BASE_MEDIDA) {
			continue;
		}
		todos.push_back(int(s));
		if (cx * cx + cz * cz < 1.0f || std::fabs(ang_dif(ang0, std::atan2(cx, cz))) < 1.75f) {
			lado.push_back(int(s));
		}
	}
	const std::vector<int> &lista = lado.empty() ? todos : lado;
	for (int tenta = 0; tenta < 48; tenta++) {
		float cx = m.x, cz = m.z, meia = 4.0f;
		if (!lista.empty()) {
			const Estrutura &st = estruturas_[lista[std::min(int(lista.size()) - 1, int(sorte() * float(lista.size())))]];
			cx = gx0_ + float(st.i0 + st.i1 + 1) * 0.5f * gp_;
			cz = gz0_ + float(st.j0 + st.j1 + 1) * 0.5f * gp_;
			meia = 0.5f * gp_ * float(std::max(st.i1 - st.i0 + 1, st.j1 - st.j0 + 1));
		}
		// do lado do prédio virado para a entrada, aberto até a volta inteira nas últimas tentativas
		const float abre = tenta < 24 ? 1.4f : 6.28f;
		const float a = std::atan2(x - cx, z - cz) + (sorte() - 0.5f) * abre;
		const float r = meia + 2.5f + 3.5f * sorte();
		const float sx = cx + std::sin(a) * r, sz = cz + std::cos(a) * r;
		const int c = celula(sx, sz);
		if (c < 0 || bloqueado(sx, sz) || !std::isfinite(dist_[c])) {
			continue;
		}
		bool folga = true;
		for (int oz = -1; oz <= 1 && folga; oz++) {
			for (int ox = -1; ox <= 1 && folga; ox++) {
				folga = !bloqueado(sx + ox * gp_, sz + oz * gp_);
			}
		}
		if (!folga) {
			continue;
		}
		Tunel t;
		t.entrada = Vector3(x, altura(x, z), z);
		t.saida = Vector3(sx, altura(sx, sz), sz);
		t.onda = onda;
		t.id = ++tunel_id_;
		tuneis_.push_back(t);
		return int(tuneis_.size()) - 1;
	}
	return -1;
}

// O escavador (doc §76). Investindo, longe da base e sem presa, ele afunda; embaixo da terra, anda reto até a saída
// do túnel dele, fora do hash (não leva tiro); chegando, espera a vez (saem um depois do outro) e sobe. Fora da
// terra, ataca como os outros, e não cava de novo.
void Enxame::cuidar_tuneis(float dt) {
	for (Tunel &t : tuneis_) {
		t.t += dt;
		t.dentro = t.cavando = 0;
		t.falta = std::numeric_limits<float>::infinity();
	}
	const bool tem_base = !alvos_.empty();
	const Vector3 m = tem_base ? alvos_[0] : Vector3();
	const float longe = raio_base_ + TUNEL_FORA;
	for (int i = 0; i < n_; i++) {
		if (!vivo_[i] || !especies_[esp_[i]].cava) {
			continue;
		}
		const int k = tun_[i];
		const uint8_t est = est_[i];
		const float s = esc_[i] * especies_[esp_[i]].escala;
		if (k >= 0 && (k >= int(tuneis_.size()) || (est != CAVA && est != TUNEL && est != SAI))) {
			tun_[i] = -1; // jogado longe enquanto cavava: perdeu o túnel e pode cavar de novo
			continue;
		}
		if (k == -1) {
			if (!tem_base || est != ANDA || modo_[i] != INVESTE || casa_[i] >= 0 || atac_[i] || pend_[i] > 0.0f || campo_de(i) != 0) {
				continue;
			}
			const float dx = px_[i] - m.x, dz = pz_[i] - m.z;
			if (dx * dx + dz * dz < longe * longe) {
				continue;
			}
			int tk = -1;
			for (size_t q = 0; q < tuneis_.size(); q++) {
				const Tunel &t = tuneis_[q];
				if (t.aberto && t.onda == onda_[i] && (t.primeira < 0.0f || t.t - t.primeira < TUNEL_FICA - 5.0f) &&
						Vector2(t.entrada.x - px_[i], t.entrada.z - pz_[i]).length() < TUNEL_JUNTA) {
					tk = int(q);
					break;
				}
			}
			if (tk < 0) {
				tk = abrir_tunel(px_[i], pz_[i], onda_[i]);
			}
			if (tk < 0) {
				tun_[i] = -2; // não achou onde sair: anda como os outros
				continue;
			}
			tun_[i] = int16_t(tk);
			est_[i] = CAVA;
			t_est_[i] = 0.0f;
			vx_[i] = vy_[i] = vz_[i] = 0.0f;
			atac_[i] = 0;
			Tunel &nt = tuneis_[tk];
			head_[i] = std::atan2(nt.saida.x - px_[i], nt.saida.z - pz_[i]);
			// já conta neste passo: senão o túnel novo, vazio, fecharia logo abaixo
			nt.cavando++;
			nt.falta = std::min(nt.falta, CAVA_TEMPO + std::max(TUNEL_MIN, Vector2(nt.saida.x - px_[i], nt.saida.z - pz_[i]).length() / TUNEL_VEL));
			evento(px_[i], altura(px_[i], pz_[i]), pz_[i], 1);
			continue;
		}
		if (k < 0) {
			continue; // -2: já cavou
		}
		Tunel &t = tuneis_[k];
		if (est == CAVA) {
			const float f = std::min(1.0f, t_est_[i] / CAVA_TEMPO);
			py_[i] = altura(px_[i], pz_[i]) - CAVA_FUNDO * s * f * f;
			t.cavando++;
			const float d = Vector2(t.saida.x - px_[i], t.saida.z - pz_[i]).length();
			t.falta = std::min(t.falta, CAVA_TEMPO - t_est_[i] + std::max(TUNEL_MIN, d / TUNEL_VEL));
			if (f >= 1.0f) {
				// a saída de cada um, um pouco em volta da do túnel (se a volta estiver livre)
				float ex = t.saida.x, ez = t.saida.z;
				const float a = sorte() * 2.0f * PI_F, r = 1.2f * sorte();
				if (!bloqueado(ex + std::sin(a) * r, ez + std::cos(a) * r)) {
					ex += std::sin(a) * r;
					ez += std::cos(a) * r;
				}
				const float T = std::max(TUNEL_MIN, Vector2(ex - px_[i], ez - pz_[i]).length() / TUNEL_VEL);
				est_[i] = TUNEL;
				t_est_[i] = 0.0f;
				offx_[i] = ex;
				offz_[i] = ez;
				espera_[i] = T;
				vx_[i] = (ex - px_[i]) / T;
				vz_[i] = (ez - pz_[i]) / T;
			}
		} else if (est == TUNEL) {
			t.dentro++;
			if (espera_[i] > 0.0f) {
				px_[i] += vx_[i] * dt;
				pz_[i] += vz_[i] * dt;
			} else {
				px_[i] = offx_[i];
				pz_[i] = offz_[i];
			}
			py_[i] = altura(px_[i], pz_[i]) - CAVA_FUNDO * s;
			t.falta = std::min(t.falta, std::max(espera_[i], t.ultima + TUNEL_ENTRE - t.t));
			if (espera_[i] <= 0.0f && t.t - t.ultima >= TUNEL_ENTRE) {
				est_[i] = SAI;
				t_est_[i] = 0.0f;
				vx_[i] = vz_[i] = 0.0f;
				t.ultima = t.t;
				t.sairam++;
				if (t.primeira < 0.0f) {
					t.primeira = t.t;
				}
				head_[i] = ohead_[i] = std::atan2(m.x - px_[i], m.z - pz_[i]);
				ox_[i] = px_[i];
				oz_[i] = pz_[i];
				evento(px_[i], altura(px_[i], pz_[i]), pz_[i], 2);
			}
		} else { // SAI
			const float f = std::min(1.0f, t_est_[i] / SAI_TEMPO);
			py_[i] = altura(px_[i], pz_[i]) - CAVA_FUNDO * s * (1.0f - f) * (1.0f - f);
			if (f >= 1.0f) {
				est_[i] = ANDA;
				t_est_[i] = 0.0f;
				modo_[i] = INVESTE;
				tun_[i] = -2;
				espera_[i] = 0.0f;
			}
		}
	}
	// o túnel fecha quando ninguém mais está nele e o buraco já ficou aberto o tempo dele (ou todos morreram cavando)
	bool algum = false;
	for (Tunel &t : tuneis_) {
		if (!t.aberto) {
			continue;
		}
		if (t.dentro == 0 && t.cavando == 0 && (t.primeira < 0.0f || t.t - t.primeira > TUNEL_FICA)) {
			t.aberto = false;
		} else {
			algum = true;
		}
	}
	if (!algum && !tuneis_.empty()) {
		bool usando = false;
		for (int i = 0; i < n_ && !usando; i++) {
			usando = vivo_[i] && tun_[i] >= 0;
		}
		if (!usando) {
			tuneis_.clear();
		}
	}
}

// Onde o preso sai da terra (doc §90): com caminho onde ele está, até FUGA_PASSOS células adiante pela seta do campo,
// parando antes de uma estrutura (não passa por baixo de muro); sem caminho, a célula com caminho mais perto, em
// anéis até FUGA_BUSCA. A saída precisa de folga (as 8 vizinhas livres). False se não achou.
bool Enxame::saida_fuga(int i, float &sx, float &sz) const {
	const int cp = campo_de(i);
	const std::vector<float> &dist = cp > 0 ? cacas_[cp - 1].dist : dist_;
	const int c0 = celula(px_[i], pz_[i]);
	if (c0 < 0 || int(dist.size()) != gnx_ * gnz_) {
		return false;
	}
	auto livre = [&](int c) { return !bloq_[c] && estr_[c] < 0 && std::isfinite(dist[c]); };
	auto folga = [&](int c) {
		const int cx = c % gnx_, cz = c / gnx_;
		for (int oz = -1; oz <= 1; oz++) {
			for (int ox = -1; ox <= 1; ox++) {
				const int nx = cx + ox, nz = cz + oz;
				if (nx < 0 || nz < 0 || nx >= gnx_ || nz >= gnz_ || bloq_[nz * gnx_ + nx] || estr_[nz * gnx_ + nx] >= 0) {
					return false;
				}
			}
		}
		return true;
	};
	int melhor = -1;
	if (livre(c0)) {
		int c = c0;
		for (int k = 0; k < FUGA_PASSOS; k++) {
			const int n = seta(cp, c);
			if (n < 0 || !livre(n)) {
				break;
			}
			c = n;
			if (folga(c)) {
				melhor = c;
			}
			if (dist[c] <= 0.0f) {
				break;
			}
		}
	} else {
		const int cx0 = c0 % gnx_, cz0 = c0 / gnx_;
		const int R = int(FUGA_BUSCA / gp_);
		for (int r = 1; r <= R && melhor < 0; r++) {
			int md = 1 << 30;
			for (int oz = -r; oz <= r; oz++) {
				const int passo = (oz == -r || oz == r) ? 1 : 2 * r;
				for (int ox = -r; ox <= r; ox += passo) {
					const int nx = cx0 + ox, nz = cz0 + oz;
					if (nx < 0 || nz < 0 || nx >= gnx_ || nz >= gnz_) {
						continue;
					}
					const int c = nz * gnx_ + nx;
					const int d = ox * ox + oz * oz;
					if (d < md && livre(c) && folga(c)) {
						md = d;
						melhor = c;
					}
				}
			}
		}
	}
	if (melhor < 0) {
		return false;
	}
	sx = gx0_ + (float(melhor % gnx_) + 0.5f) * gp_;
	sz = gz0_ + (float(melhor / gnx_) + 0.5f) * gp_;
	return true;
}

// Os presos que cavam (doc §90, a C1), na thread principal: o vigia pediu (`fuga_` 1), aqui se acha a saída e ele
// afunda; embaixo da terra anda reto até ela (fora do hash: não leva tiro) e sobe. É o cavar do escavador (§76), com
// a mesma terra voando, mas sozinho e sem túnel na tela.
void Enxame::cuidar_fugas(float dt) {
	for (int i = 0; i < n_; i++) {
		if (!vivo_[i] || fuga_[i] == 0) {
			continue;
		}
		const float s = esc_[i] * especies_[esp_[i]].escala;
		if (fuga_[i] == 1) {
			fuga_[i] = 0;
			float sx, sz;
			if (est_[i] != ANDA || !saida_fuga(i, sx, sz)) {
				continue;
			}
			fuga_[i] = 2;
			fugas_++;
			est_[i] = CAVA;
			t_est_[i] = 0.0f;
			vx_[i] = vy_[i] = vz_[i] = 0.0f;
			atac_[i] = 0;
			pend_[i] = 0.0f;
			segue_[i] = 0.0f;
			offx_[i] = sx;
			offz_[i] = sz;
			head_[i] = std::atan2(sx - px_[i], sz - pz_[i]);
			evento(px_[i], altura(px_[i], pz_[i]), pz_[i], 1);
			continue;
		}
		const uint8_t est = est_[i];
		if (est == CAVA) {
			const float f = std::min(1.0f, t_est_[i] / CAVA_TEMPO);
			py_[i] = altura(px_[i], pz_[i]) - CAVA_FUNDO * s * f * f;
			if (f >= 1.0f) {
				const float ex = offx_[i] - px_[i], ez = offz_[i] - pz_[i];
				const float T = std::max(FUGA_MIN, std::sqrt(ex * ex + ez * ez) / TUNEL_VEL);
				est_[i] = TUNEL;
				t_est_[i] = 0.0f;
				espera_[i] = T;
				vx_[i] = ex / T;
				vz_[i] = ez / T;
			}
		} else if (est == TUNEL) {
			if (espera_[i] > 0.0f) {
				px_[i] += vx_[i] * dt;
				pz_[i] += vz_[i] * dt;
			} else {
				px_[i] = offx_[i];
				pz_[i] = offz_[i];
				est_[i] = SAI;
				t_est_[i] = 0.0f;
				vx_[i] = vz_[i] = 0.0f;
				ox_[i] = px_[i];
				oz_[i] = pz_[i];
				evento(px_[i], altura(px_[i], pz_[i]), pz_[i], 2);
			}
			py_[i] = altura(px_[i], pz_[i]) - CAVA_FUNDO * s;
		} else if (est == SAI) {
			const float f = std::min(1.0f, t_est_[i] / SAI_TEMPO);
			py_[i] = altura(px_[i], pz_[i]) - CAVA_FUNDO * s * (1.0f - f) * (1.0f - f);
			if (f >= 1.0f) {
				est_[i] = ANDA;
				t_est_[i] = 0.0f;
				fuga_[i] = 0;
				vig_x_[i] = px_[i];
				vig_z_[i] = pz_[i];
				vig_t_[i] = 0.0f;
			}
		} else {
			fuga_[i] = 0; // jogado longe no meio (sacudido) ou recuando: desiste
		}
	}
}

PackedFloat32Array Enxame::tuneis() const {
	PackedFloat32Array r;
	for (const Tunel &t : tuneis_) {
		if (!t.aberto) {
			continue;
		}
		const float falta = t.primeira >= 0.0f ? -(t.t - t.primeira) : (std::isfinite(t.falta) ? t.falta : 999.0f);
		for (float v : { float(t.id), t.saida.x, t.saida.y, t.saida.z, falta, float(t.dentro + t.cavando), float(t.sairam), t.entrada.x, t.entrada.y, t.entrada.z }) {
			r.push_back(v);
		}
	}
	return r;
}

// A vespa-bomba (doc §76), nas threads do movimento: só lê as estruturas. Com a onda chegando ou esperando, paira no
// ponto dela do arco; investindo, escolhe o prédio mais perto, voa alto até perto dele e mergulha. Chegando, pede o
// estouro (`estoura_`), que a thread principal faz.
void Enxame::mover_bomba(int i, float dt, float &dano_alvo) {
	(void)dano_alvo;
	const Especie &e = especies_[esp_[i]];
	const float raio = e.raio * esc_[i];
	const float vel = e.vel * (0.85f + 0.3f * tom_[i]);
	const float x = ox_[i], y = oy_[i], z = oz_[i];
	const float chao = altura(x, z);
	const float balanco = 0.4f * std::sin((t_est_[i] + tom_[i] * 7.0f) * 1.5f);
	float tx = x, tz = z, ty = chao + BOMBA_ALTURA + balanco;
	float quer = vel;
	float acel = std::min(1.0f, 2.5f * dt);
	if (est_[i] == RECUA) {
		tx = recua_.x;
		tz = recua_.z;
		voo_[i] = 0;
	} else if (modo_[i] != INVESTE && onda_[i] >= 0 && size_t(onda_[i]) < ondas_.size()) {
		voo_[i] = 0;
		ponto_espera(i, tx, tz);
		ty = chao + 6.0f + balanco;
		const float ex = tx - x, ez = tz - z;
		if (modo_[i] == CHEGA && ex * ex + ez * ez < 64.0f) {
			modo_[i] = ESPERA;
		}
		quer = modo_[i] == ESPERA ? vel * 0.3f : vel;
	} else {
		int a = alvo_e_[i];
		if (a < 0 || a >= int(estruturas_.size()) || !estruturas_[a].viva) {
			const int antes = a;
			a = -1;
			float melhor = std::numeric_limits<float>::infinity();
			for (size_t s = 0; s < estruturas_.size(); s++) {
				const Estrutura &st = estruturas_[s];
				if (!st.viva) {
					continue;
				}
				const float cx = gx0_ + float(st.i0 + st.i1 + 1) * 0.5f * gp_ - x;
				const float cz = gz0_ + float(st.j0 + st.j1 + 1) * 0.5f * gp_ - z;
				const float d = std::sqrt(cx * cx + cz * cz) * (st.tipo == PAREDE ? 3.0f : 1.0f);
				if (d < melhor) {
					melhor = d;
					a = int(s);
				}
			}
			alvo_e_[i] = a;
			if (antes >= 0 && voo_[i] == 1) {
				voo_[i] = 0; // o alvo caiu no meio do mergulho: sobe e escolhe outro
				t_est_[i] = 0.0f;
			}
		}
		bool tem = false;
		Vector3 alvo;
		if (a >= 0) {
			const Estrutura &st = estruturas_[a];
			alvo.x = gx0_ + float(st.i0 + st.i1 + 1) * 0.5f * gp_;
			alvo.z = gz0_ + float(st.j0 + st.j1 + 1) * 0.5f * gp_;
			alvo.y = altura(alvo.x, alvo.z) + 1.5f;
			tem = true;
		} else if (!alvos_.empty() || campo_de(i) > 0) {
			alvo = alvo_perto(campo_de(i), x, z) + Vector3(0.0f, 1.0f, 0.0f);
			tem = true;
		}
		if (tem) {
			const float rx = alvo.x - x, rz = alvo.z - z;
			const float dh = std::sqrt(rx * rx + rz * rz);
			if (voo_[i] != 1) {
				voo_[i] = 0;
				tx = alvo.x;
				tz = alvo.z;
				ty = std::max(chao, alvo.y) + BOMBA_ALTURA + balanco;
				if (dh < BOMBA_MERGULHO) {
					voo_[i] = 1;
					t_est_[i] = 0.0f;
					aviso_[i] = AVISO_MERGULHO; // o assobio do mergulho (doc §116)
				}
			} else {
				tx = alvo.x;
				ty = alvo.y;
				tz = alvo.z;
				quer = vel * 1.9f;
				acel = std::min(1.0f, 5.0f * dt);
				const float dy = y - alvo.y;
				const float lim = BOMBA_ACERTO + raio;
				if (dh * dh + dy * dy < lim * lim || y < chao + 0.6f || t_est_[i] > 5.0f) {
					estoura_[i] = 1;
				}
			}
		}
	}
	float dx = tx - x, dy = ty - y, dz = tz - z;
	const float l = std::sqrt(dx * dx + dy * dy + dz * dz);
	if (l > 1e-3f) {
		dx /= l;
		dy /= l;
		dz /= l;
	}
	if (voo_[i] != 1) {
		quer = std::min(quer, l * 3.0f + 1.0f);
	}
	const float vx = vx_[i] + (dx * quer - vx_[i]) * acel;
	const float vy = vy_[i] + (dy * quer - vy_[i]) * acel;
	const float vz = vz_[i] + (dz * quer - vz_[i]) * acel;
	// separação só entre quem voa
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
				const float soma = (raio + especies_[esp_[o]].raio * esc_[o]) * 1.5f;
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
	const float k_sep = voo_[i] == 1 ? 0.1f : 0.4f; // no mergulho, quase não desvia
	const float nx = x + vx * dt + sx * k_sep;
	const float nz = z + vz * dt + sz * k_sep;
	const float ny = std::max(altura(nx, nz) + 0.4f, y + vy * dt);
	px_[i] = nx;
	py_[i] = ny;
	pz_[i] = nz;
	vx_[i] = vx;
	vy_[i] = vy;
	vz_[i] = vz;
	if (vx * vx + vz * vz > 0.25f) {
		head_[i] = ohead_[i] + ang_dif(ohead_[i], std::atan2(vx, vz)) * std::min(1.0f, 6.0f * dt);
	}
	fase_[i] = ofase_[i] + 3.0f * dt;
}

// A vespa que chegou ao alvo estoura (a morte dela faz o estouro: `ferir`).
void Enxame::cuidar_bombas() {
	for (int i = 0; i < n_; i++) {
		if (vivo_[i] && estoura_[i]) {
			estoura_[i] = 0;
			ferir(i, vida_[i] + 1.0f);
		}
	}
}

// O estouro da vespa: fere as estruturas a até BOMBA_RAIO (contando a altura: no alto, derrubada longe do chão, não
// pega o muro) e as presas (mais no meio). Os insetos em volta não sentem.
void Enxame::explodir(int i) {
	const float x = px_[i], y = py_[i], z = pz_[i];
	evento(x, y, z, 0);
	const float chao = altura(x, z);
	const float acima = std::max(0.0f, y - (chao + 4.0f)); // as estruturas vão até uns 4 m
	if (acima < BOMBA_RAIO && gnx_ > 0) {
		const float rh = std::sqrt(BOMBA_RAIO * BOMBA_RAIO - acima * acima);
		const int n = int(std::ceil(rh / gp_));
		std::vector<int> feitas;
		bool alvo = false;
		for (int oz = -n; oz <= n; oz++) {
			for (int ox = -n; ox <= n; ox++) {
				const float cx = x + ox * gp_, cz = z + oz * gp_;
				if (float(ox * ox + oz * oz) * gp_ * gp_ > (rh + gp_) * (rh + gp_)) {
					continue;
				}
				const int cel = estrutura_em(cx, cz);
				if (cel < 0) {
					continue;
				}
				const int e = estr_[cel];
				if (std::find(feitas.begin(), feitas.end(), e) != feitas.end()) {
					continue;
				}
				feitas.push_back(e);
				Estrutura &s = estruturas_[e];
				if (!s.viva) {
					continue;
				}
				alvo = alvo || s.tipo == ALVO;
				s.vida -= BOMBA_DANO_ESTR;
				vida_mudou_ = true;
				if (s.vida <= 0.0f) {
					derrubar(e);
				}
			}
		}
		if (!alvo && !alvos_.empty() && Vector2(alvos_[0].x - x, alvos_[0].z - z).length() < rh + 2.0f) {
			dano_alvo_ += BOMBA_DANO_ESTR; // o módulo sem estrutura (as cenas de teste)
		}
	}
	for (int p = 0; p < n_presas_; p++) {
		const Vector3 meio = presas_[p].pos + Vector3(0.0f, 0.6f, 0.0f);
		const float d = meio.distance_to(Vector3(x, y, z));
		const float lim = BOMBA_RAIO + presas_[p].raio;
		if (d < lim) {
			dano_presa_[p] += BOMBA_DANO * (1.0f - 0.5f * d / lim);
		}
	}
}

// A matriz solta as crias: com a onda parada ou investindo (ou brigando com uma presa), de tantos em tantos
// segundos, uma leva por baixo do saco, na onda dela.
void Enxame::cuidar_matrizes() {
	for (int i = 0; i < n_; i++) {
		if (!vivo_[i] || !especies_[esp_[i]].matriz || crias_[i] <= 0 || est_[i] != ANDA || espera_[i] > 0.0f) {
			continue;
		}
		if (modo_[i] == CHEGA && !atac_[i]) {
			continue;
		}
		const int n = std::min<int>(MATRIZ_LEVA, crias_[i]);
		crias_[i] = int16_t(crias_[i] - n);
		espera_[i] = MATRIZ_INTERVALO * (0.85f + 0.3f * sorte());
		const float s = esc_[i] * especies_[esp_[i]].escala;
		const Vector3 c(px_[i] - std::sin(head_[i]) * 1.4f * s, py_[i], pz_[i] - std::cos(head_[i]) * 1.4f * s);
		Ordem o{ n, c, 0.9f * s, RASTEJADOR };
		o.onda = onda_[i];
		o.esc = CRIA_ESC;
		o.vida_k = CRIA_VIDA;
		fila_.push_back(o);
		bate_[i] = 1.0f;
		evento(c.x, c.y + 1.0f * s, c.z, 3);
	}
}

// O tiro que vem por trás na matriz (o `f` da couraça é o das costas) acerta o saco e mata uma cria de dentro.
void Enxame::acertou_saco(int i, float f) {
	const Especie &e = especies_[esp_[i]];
	if (e.matriz && f > 1.0f && crias_[i] > 0) {
		crias_[i]--;
	}
}

int Enxame::crias_total() const {
	int t = 0;
	for (int i = 0; i < n_; i++) {
		if (vivo_[i] && especies_[esp_[i]].matriz) {
			t += crias_[i];
		}
	}
	return t;
}

PackedFloat32Array Enxame::tirar_eventos() {
	PackedFloat32Array r;
	r.resize(int64_t(eventos_.size()));
	for (size_t k = 0; k < eventos_.size(); k++) {
		r.set(int64_t(k), eventos_[k]);
	}
	eventos_.clear();
	return r;
}

// ------------------------------------------------------------------ dano

int Enxame::area(const Vector3 &centro, float raio, float dano) {
	int mortos = 0;
	morte_tipo_ = MORTE_ARREMESSO; // a explosão joga os mortos para longe do centro (doc §112)
	morte_de_ = centro;
	morte_raio_ = raio;
	morte_forca_ = 4.0f + std::min(raio, 4.0f);
	const float m = raio + 2.0f;
	na_caixa(centro.x - m, centro.z - m, centro.x + m, centro.z + m, [&](int i) {
		const Especie &e = especies_[esp_[i]];
		const float r = e.raio * esc_[i];
		const float cy = py_[i] + e.centro * esc_[i];
		const float dx = px_[i] - centro.x, dy = cy - centro.y, dz = pz_[i] - centro.z;
		const float lim = raio + r;
		if (dx * dx + dy * dy + dz * dz <= lim * lim) {
			ferir(i, dano);
			if (!vivo_[i]) {
				mortos++;
			}
		}
	});
	morte_tipo_ = MORTE_TOMBO;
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
					const Vector3 cen(px_[i], py_[i] + e.centro * esc_[i], pz_[i]);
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
	acertou_saco(i, f);
	ferir(i, dano * f);
	r["ponto"] = a + (b - a) * t;
	r["blindado"] = f < 1.0f;
	r["morreu"] = !vivo_[i];
	r["indice"] = i;
	r["especie"] = int(esp_[i]);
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

int Enxame::cone(const Vector3 &origem, const Vector3 &direcao, float angulo, float alcance, float dano, bool fogo) {
	const Vector3 d = direcao.normalized();
	morte_tipo_ = fogo ? MORTE_QUEIMA : MORTE_TOMBO; // o lança-chamas deixa a carcaça queimada (doc §112)
	const float cosmin = std::cos(angulo);
	int mortos = 0;
	na_caixa(origem.x - alcance, origem.z - alcance, origem.x + alcance, origem.z + alcance, [&](int i) {
		const Vector3 v(px_[i] - origem.x, py_[i] + especies_[esp_[i]].centro * esc_[i] - origem.y, pz_[i] - origem.z);
		const float l = v.length();
		// Grudado no robô, a espada pega mesmo atrás (é o golpe que limpa as costas).
		if (l < 1e-3f || l > alcance || (est_[i] != PRESO && v.dot(d) / l < cosmin)) {
			return;
		}
		const float f = couraca(i, origem.x, origem.z);
		acertou_saco(i, f);
		ferir(i, dano * f);
		if (!vivo_[i]) {
			mortos++;
		}
	});
	morte_tipo_ = MORTE_TOMBO;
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
		const Vector3 p(px_[i], py_[i] + e.centro * esc_[i], pz_[i]);
		const float f = couraca(i, de.x, de.z);
		acertou_saco(i, f);
		ferir(i, dano * f);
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
		const float cy = py_[i] + e.centro * esc_[i];
		const float dx = px_[i] - ponto.x, dy = cy - ponto.y, dz = pz_[i] - ponto.z;
		const float d2 = dx * dx + dy * dy + dz * dz;
		if (d2 < melhor) {
			melhor = d2;
			r = Vector3(px_[i], cy, pz_[i]);
		}
	});
	return r;
}

// O voador mais perto de `ponto` até `raio` (a torre antiaérea, doc §76), ou INF.
Vector3 Enxame::mais_perto_voa(const Vector3 &ponto, float raio) const {
	const float inf = std::numeric_limits<float>::infinity();
	Vector3 r(inf, inf, inf);
	float melhor = raio * raio;
	na_caixa(ponto.x - raio, ponto.z - raio, ponto.x + raio, ponto.z + raio, [&](int i) {
		if (!especies_[esp_[i]].voa || est_[i] == RECUA) {
			return;
		}
		const float dx = px_[i] - ponto.x, dy = py_[i] - ponto.y, dz = pz_[i] - ponto.z;
		const float d2 = dx * dx + dy * dy + dz * dz;
		if (d2 < melhor) {
			melhor = d2;
			r = Vector3(px_[i], py_[i], pz_[i]);
		}
	});
	return r;
}

// O meio do bando mais denso no chão entre `minimo` e `raio` de `ponto` (a torre pesada, doc §78), ou INF. Olha até
// uns 24 insetos do anel, conta quantos há a até `area` de cada um e devolve a média dos vizinhos do que tem mais
// (no empate, o mais perto). Quem voa, quem recua e quem está grudado numa presa ficam de fora; quem está embaixo da
// terra nem entra no hash.
Vector3 Enxame::mais_denso(const Vector3 &ponto, float raio, float minimo, float area) const {
	const float inf = std::numeric_limits<float>::infinity();
	Vector3 r(inf, inf, inf);
	const float r2 = raio * raio, m2 = minimo * minimo, a2 = area * area;
	std::vector<int> cand;
	cand.reserve(64);
	auto serve = [&](int i) {
		const int st = est_[i];
		return !especies_[esp_[i]].voa && st != PRESO && st != RECUA;
	};
	na_caixa(ponto.x - raio, ponto.z - raio, ponto.x + raio, ponto.z + raio, [&](int i) {
		if (!serve(i)) {
			return;
		}
		const float dx = px_[i] - ponto.x, dz = pz_[i] - ponto.z;
		const float d2 = dx * dx + dz * dz;
		if (d2 <= r2 && d2 >= m2) {
			cand.push_back(i);
		}
	});
	if (cand.empty()) {
		return r;
	}
	const size_t passo = std::max<size_t>(1, cand.size() / 24);
	int melhor = 0;
	float melhor_d = 0.0f;
	for (size_t k = 0; k < cand.size(); k += passo) {
		const int i = cand[k];
		int n = 0;
		float sx = 0.0f, sy = 0.0f, sz = 0.0f;
		na_caixa(px_[i] - area, pz_[i] - area, px_[i] + area, pz_[i] + area, [&](int j) {
			if (!serve(j)) {
				return;
			}
			const float dx = px_[j] - px_[i], dz = pz_[j] - pz_[i];
			if (dx * dx + dz * dz <= a2) {
				n++;
				sx += px_[j];
				sy += py_[j];
				sz += pz_[j];
			}
		});
		const float dx = px_[i] - ponto.x, dz = pz_[i] - ponto.z;
		const float d2 = dx * dx + dz * dz;
		if (n > melhor || (n == melhor && d2 < melhor_d)) {
			melhor = n;
			melhor_d = d2;
			r = Vector3(sx / n, sy / n, sz / n);
		}
	}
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

// A pancada de uma máquina (doc §67): quem anda no chão a até `raio` de `centro` (e até 4 m acima ou abaixo dele)
// voa para fora com `forca` m/s, mais forte perto do meio, cai tonto e leva `dano`. Quem estava grudado numa
// presa se solta. Quem voa não sente. Devolve quantos foram jogados.
int Enxame::empurrar(const Vector3 &centro, float raio, float forca, float dano) {
	morte_tipo_ = MORTE_ARREMESSO; // a pancada joga os mortos longe (doc §112)
	morte_de_ = centro;
	morte_raio_ = raio;
	morte_forca_ = std::min(8.0f, 3.0f + forca * 0.4f);
	int t = 0;
	const float m = raio + 2.0f;
	na_caixa(centro.x - m, centro.z - m, centro.x + m, centro.z + m, [&](int i) {
		if (!vivo_[i] || especies_[esp_[i]].voa) {
			return;
		}
		const float r = especies_[esp_[i]].raio * esc_[i];
		const float dx = px_[i] - centro.x, dz = pz_[i] - centro.z;
		const float d2 = dx * dx + dz * dz;
		if (d2 > (raio + r) * (raio + r) || std::abs(py_[i] - centro.y) > 4.0f) {
			return;
		}
		const float l = std::sqrt(d2);
		float ux = 1.0f, uz = 0.0f;
		if (l > 1e-3f) {
			ux = dx / l;
			uz = dz / l;
		}
		const float f = forca * (1.0f - 0.4f * std::min(1.0f, l / std::max(raio, 0.1f)));
		est_[i] = ATORDOADO;
		t_est_[i] = 0.0f;
		vx_[i] = ux * f;
		vz_[i] = uz * f;
		vy_[i] = 3.0f + f * 0.3f;
		t++;
		ferir(i, dano);
	});
	morte_tipo_ = MORTE_TOMBO;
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

int Enxame::especie(int i) const {
	if (i < 0 || i >= n_ || !vivo_[i]) {
		return -1;
	}
	return esp_[i];
}

void Enxame::definir_elites(float fracao) {
	elite_frac_ = std::clamp(fracao, 0.0f, 1.0f);
}

bool Enxame::elite(int i) const {
	return i >= 0 && i < n_ && vivo_[i] && elite_[i];
}

int Enxame::vivos_elite() const {
	int t = 0;
	for (int i = 0; i < n_; i++) {
		t += vivo_[i] && elite_[i] ? 1 : 0;
	}
	return t;
}

float Enxame::rumo(int i) const {
	if (i < 0 || i >= n_) {
		return 0.0f;
	}
	return head_[i];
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

// As mortes desde a última leitura, de quatro em quatro: x, y (o meio do corpo), z e a espécie.
PackedFloat32Array Enxame::tirar_mortes() {
	PackedFloat32Array r;
	r.resize(int64_t(mortes_.size()));
	for (size_t k = 0; k < mortes_.size(); k++) {
		r.set(int64_t(k), mortes_[k]);
	}
	mortes_.clear();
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
// As carcaças paradas no chão (não as que ainda voam da morte) a até `raio` de `ponto`, de quatro em quatro
// números: x, y, z e a espécie. O estudo de perto (doc §134) cataloga a espécie por uma delas.
PackedFloat32Array Enxame::carcacas_perto(const Vector3 &ponto, float raio) const {
	PackedFloat32Array r;
	const float r2 = raio * raio;
	for (const Carcaca &c : carc_) {
		if (c.idade >= carc_vida_ || c.cai) {
			continue;
		}
		const float dx = c.x - ponto.x, dz = c.z - ponto.z;
		if (dx * dx + dz * dz <= r2) {
			r.append(c.x);
			r.append(c.y);
			r.append(c.z);
			r.append(float(std::clamp(c.esp, 0, ESPECIES - 1)));
		}
	}
	return r;
}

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
			r = Vector3(c.x, c.cai ? c.ay : c.y, c.z);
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

// ------------------------------------------------------------------ ligação com a Godot

void Enxame::_bind_methods() {
	ClassDB::bind_method(D_METHOD("configurar", "max_insetos", "max_carcacas"), &Enxame::configurar);
	ClassDB::bind_method(D_METHOD("definir_chao", "origem_x", "origem_z", "passo", "nx", "nz", "alturas"), &Enxame::definir_chao);
	ClassDB::bind_method(D_METHOD("bloquear", "x0", "z0", "x1", "z1", "sim"), &Enxame::bloquear);
	ClassDB::bind_method(D_METHOD("definir_alvos", "pontos"), &Enxame::definir_alvos);
	ClassDB::bind_method(D_METHOD("definir_especie", "esp", "vida", "velocidade", "raio", "escala", "mordida"), &Enxame::definir_especie);
	ClassDB::bind_method(D_METHOD("definir_robo", "pos", "no_ar"), &Enxame::definir_robo);
	ClassDB::bind_method(D_METHOD("definir_raio_robo", "raio"), &Enxame::definir_raio_robo);
	ClassDB::bind_method(D_METHOD("definir_perseguicao", "raio"), &Enxame::definir_perseguicao);
	ClassDB::bind_method(D_METHOD("versao"), &Enxame::versao);
	ClassDB::bind_method(D_METHOD("presas_max"), &Enxame::presas_max);
	ClassDB::bind_method(D_METHOD("definir_presas", "posicoes", "raios", "no_ar"), &Enxame::definir_presas);
	ClassDB::bind_method(D_METHOD("estrutura", "x0", "z0", "x1", "z1", "vida", "tipo"), &Enxame::estrutura);
	ClassDB::bind_method(D_METHOD("remover_estrutura", "id"), &Enxame::remover_estrutura);
	ClassDB::bind_method(D_METHOD("vida_estrutura", "id"), &Enxame::vida_estrutura);
	ClassDB::bind_method(D_METHOD("definir_vida_estrutura", "id", "vida"), &Enxame::definir_vida_estrutura);
	ClassDB::bind_method(D_METHOD("estruturas_caidas"), &Enxame::estruturas_caidas);
	ClassDB::bind_method(D_METHOD("definir_vida_carcaca", "segundos"), &Enxame::definir_vida_carcaca);
	ClassDB::bind_method(D_METHOD("carcaca_perto", "ponto", "raio"), &Enxame::carcaca_perto);
	ClassDB::bind_method(D_METHOD("carcacas_perto", "ponto", "raio"), &Enxame::carcacas_perto);
	ClassDB::bind_method(D_METHOD("carcacas_em", "ponto", "raio"), &Enxame::carcacas_em);
	ClassDB::bind_method(D_METHOD("recolher_carcacas", "ponto", "raio", "maximo"), &Enxame::recolher_carcacas);
	ClassDB::bind_method(D_METHOD("cadeia", "a", "b", "salto", "saltos", "dano"), &Enxame::cadeia);
	ClassDB::bind_method(D_METHOD("tirar_acido_presas"), &Enxame::tirar_acido_presas);
	ClassDB::bind_method(D_METHOD("tirar_respingos"), &Enxame::tirar_respingos);
	ClassDB::bind_method(D_METHOD("tirar_mortes"), &Enxame::tirar_mortes);
	ClassDB::bind_method(D_METHOD("cuspes"), &Enxame::cuspes);
	ClassDB::bind_method(D_METHOD("soltar", "quantidade", "centro", "raio", "especie"), &Enxame::soltar);
	ClassDB::bind_method(D_METHOD("nova_onda", "de", "campo"), &Enxame::nova_onda, DEFVAL(0));
	ClassDB::bind_method(D_METHOD("novo_campo", "alvos", "centro", "raio"), &Enxame::novo_campo);
	ClassDB::bind_method(D_METHOD("definir_campo", "campo", "alvos"), &Enxame::definir_campo);
	ClassDB::bind_method(D_METHOD("apagar_campos"), &Enxame::apagar_campos);
	ClassDB::bind_method(D_METHOD("onda_campo", "onda"), &Enxame::onda_campo);
	ClassDB::bind_method(D_METHOD("soltar_frente", "quantidade", "centro", "lateral", "largura", "fundo", "especie"), &Enxame::soltar_frente);
	ClassDB::bind_method(D_METHOD("soltar_ninho", "quantidade", "centro", "raio", "especie", "por_segundo"), &Enxame::soltar_ninho);
	ClassDB::bind_method(D_METHOD("soltar_guarda", "quantidade", "centro", "raio", "especie", "casa", "por_segundo"), &Enxame::soltar_guarda);
	ClassDB::bind_method(D_METHOD("guardas_investem"), &Enxame::guardas_investem);
	ClassDB::bind_method(D_METHOD("guardas", "casa"), &Enxame::guardas);
	ClassDB::bind_method(D_METHOD("onda_estado", "onda"), &Enxame::onda_estado);
	ClassDB::bind_method(D_METHOD("investir", "onda"), &Enxame::investir);
	ClassDB::bind_method(D_METHOD("definir_espera", "distancia", "tempo_max"), &Enxame::definir_espera);
	ClassDB::bind_method(D_METHOD("esperando"), &Enxame::esperando);
	ClassDB::bind_method(D_METHOD("atacantes", "presa"), &Enxame::atacantes);
	ClassDB::bind_method(D_METHOD("raio_base"), &Enxame::raio_base);
	ClassDB::bind_method(D_METHOD("limpar"), &Enxame::limpar);
	ClassDB::bind_method(D_METHOD("recuar", "ponto"), &Enxame::recuar);
	ClassDB::bind_method(D_METHOD("passo", "dt"), &Enxame::passo);
	ClassDB::bind_method(D_METHOD("area", "centro", "raio", "dano"), &Enxame::area);
	ClassDB::bind_method(D_METHOD("segmento", "a", "b", "grossura", "dano"), &Enxame::segmento);
	ClassDB::bind_method(D_METHOD("primeiro", "a", "b", "grossura"), &Enxame::primeiro);
	ClassDB::bind_method(D_METHOD("cone", "origem", "direcao", "angulo", "alcance", "dano", "fogo"), &Enxame::cone, DEFVAL(false));
	ClassDB::bind_method(D_METHOD("perto", "ponto", "raio", "maximo"), &Enxame::perto);
	ClassDB::bind_method(D_METHOD("mais_perto", "ponto", "raio"), &Enxame::mais_perto);
	ClassDB::bind_method(D_METHOD("mais_perto_voa", "ponto", "raio"), &Enxame::mais_perto_voa);
	ClassDB::bind_method(D_METHOD("tirar_eventos"), &Enxame::tirar_eventos);
	ClassDB::bind_method(D_METHOD("tuneis"), &Enxame::tuneis);
	ClassDB::bind_method(D_METHOD("crias_total"), &Enxame::crias_total);
	ClassDB::bind_method(D_METHOD("fugas"), &Enxame::fugas);
	ClassDB::bind_method(D_METHOD("contar", "ponto", "raio"), &Enxame::contar);
	ClassDB::bind_method(D_METHOD("mais_denso", "ponto", "raio", "minimo", "area"), &Enxame::mais_denso);
	ClassDB::bind_method(D_METHOD("especies_perto", "ponto", "raio"), &Enxame::especies_perto);
	ClassDB::bind_method(D_METHOD("sacudir", "presa", "forca", "dano"), &Enxame::sacudir);
	ClassDB::bind_method(D_METHOD("empurrar", "centro", "raio", "forca", "dano"), &Enxame::empurrar);
	ClassDB::bind_method(D_METHOD("presos", "presa"), &Enxame::presos);
	ClassDB::bind_method(D_METHOD("posicao", "i"), &Enxame::posicao);
	ClassDB::bind_method(D_METHOD("especie", "i"), &Enxame::especie);
	ClassDB::bind_method(D_METHOD("rumo", "i"), &Enxame::rumo);
	ClassDB::bind_method(D_METHOD("definir_elites", "fracao"), &Enxame::definir_elites);
	ClassDB::bind_method(D_METHOD("elite", "i"), &Enxame::elite);
	ClassDB::bind_method(D_METHOD("vivos_elite"), &Enxame::vivos_elite);
	ClassDB::bind_method(D_METHOD("tirar_dano_robo"), &Enxame::tirar_dano_robo);
	ClassDB::bind_method(D_METHOD("tirar_dano_alvo"), &Enxame::tirar_dano_alvo);
	ClassDB::bind_method(D_METHOD("tirar_dano_presas"), &Enxame::tirar_dano_presas);
	ClassDB::bind_method(D_METHOD("tirar_saltos_muro"), &Enxame::tirar_saltos_muro);
	ClassDB::bind_method(D_METHOD("definir_corpo", "esp", "esqueleto"), &Enxame::definir_corpo);
	ClassDB::bind_method(D_METHOD("ligar_malha", "esp", "peca", "multimesh", "capacidade", "teto"), &Enxame::ligar_malha, DEFVAL(0));
	ClassDB::bind_method(D_METHOD("desenhados_peca", "esp", "peca"), &Enxame::desenhados_peca);
	ClassDB::bind_method(D_METHOD("capacidade_peca", "esp", "peca"), &Enxame::capacidade_peca);
	ClassDB::bind_method(D_METHOD("tirar_cortes"), &Enxame::tirar_cortes);
	ClassDB::bind_method(D_METHOD("desenhar", "alfa", "camera", "dt"), &Enxame::desenhar);
	ClassDB::bind_method(D_METHOD("altura", "x", "z"), &Enxame::altura);
	ClassDB::bind_method(D_METHOD("vivos"), &Enxame::vivos);
	ClassDB::bind_method(D_METHOD("vivos_especie", "esp"), &Enxame::vivos_especie);
	ClassDB::bind_method(D_METHOD("na_fila"), &Enxame::na_fila);
	ClassDB::bind_method(D_METHOD("mortos"), &Enxame::mortos);
	ClassDB::bind_method(D_METHOD("desenhados"), &Enxame::desenhados);
	ClassDB::bind_method(D_METHOD("carcacas"), &Enxame::carcacas);
	ClassDB::bind_method(D_METHOD("ms_passo"), &Enxame::ms_passo);
	ClassDB::bind_method(D_METHOD("ms_desenho"), &Enxame::ms_desenho);
	ClassDB::bind_method(D_METHOD("ms_campo"), &Enxame::ms_campo);
}
