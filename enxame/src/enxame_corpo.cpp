// O corpo dos insetos (doc §28): cada bicho é montado peça por peça a cada quadro, a partir do esqueleto que o
// `tools/insetos.py` grava (esqueletos.json). As patas andam por IK de dois ossos, com os pés presos no chão até
// o passo seguinte (as patas de um grupo pisam enquanto as do outro seguram, em diagonal); o corpo segue a
// ladeira, balança com o passo, empina antes do golpe e avança na hora da foice. Tudo isso é só desenho: a
// simulação (enxame.cpp) não sabe dos pés.
#include "enxame.h"

#include <godot_cpp/classes/rendering_server.hpp>
#include <godot_cpp/core/error_macros.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/basis.hpp>
#include <godot_cpp/variant/utility_functions.hpp>

#include <algorithm>
#include <chrono>
#include <cmath>
#include <cstring>

using namespace godot;

namespace {

constexpr float PI_C = 3.14159265358979f;
constexpr int BUF = 20; // floats por instância: transform 12 + cor 4 + dado livre 4
constexpr int ALOC_MIN = 16; // o menor MultiMesh reservado
constexpr int ALOC_ENCOLHE = 180; // quadros com menos de 1/4 do reservado antes de encolher
const char *NOMES_PECA[] = { "torax", "abdomen", "cabeca", "mandibula_e", "mandibula_d", "braco", "foice", "asa", "carcaca",
	"coxa_0", "canela_0", "coxa_1", "canela_1", "coxa_2", "canela_2", "cauda_0", "cauda_1", "cauda_2" };

// O tamanho a reservar para `n` em uso: a potência de 2 acima (no mínimo ALOC_MIN), até `cap`.
int tamanho_reserva(int n, int cap) {
	int a = ALOC_MIN;
	while (a < n) {
		a *= 2;
	}
	return std::min(a, std::max(cap, 1));
}
constexpr float BATE_DUR = 0.55f; // o golpe todo, do armar à volta (o dano cai em ~55%, como o `pend_` do C++)

double agora_ms_c() {
	using namespace std::chrono;
	return duration<double, std::milli>(steady_clock::now().time_since_epoch()).count();
}

Vector3 v3(const Variant &v) {
	const Array a = v;
	if (a.size() < 3) {
		return Vector3();
	}
	return Vector3(float(a[0]), float(a[1]), float(a[2]));
}

Vector3 espelho(const Vector3 &v, float lado) {
	return Vector3(v.x * lado, v.y, v.z);
}

float ang_dif_c(float a, float b) {
	float d = b - a;
	while (d > PI_C) {
		d -= 2.0f * PI_C;
	}
	while (d < -PI_C) {
		d += 2.0f * PI_C;
	}
	return d;
}

float suave(float t) {
	t = std::clamp(t, 0.0f, 1.0f);
	return t * t * (3.0f - 2.0f * t);
}

// IK de dois ossos: o joelho, dobrado para o lado do `polo`.
void ik2(const Vector3 &a, const Vector3 &alvo, float l1, float l2, const Vector3 &polo, Vector3 &joelho, Vector3 &perp) {
	Vector3 d = alvo - a;
	float dist = d.length();
	if (dist < 1e-4f) {
		d = Vector3(0.0f, -1.0f, 0.0f);
		dist = 1e-4f;
	}
	const Vector3 dir = d / dist;
	const float dc = std::clamp(dist, std::fabs(l1 - l2) + 1e-3f, l1 + l2 - 1e-3f);
	perp = polo - dir * polo.dot(dir);
	if (perp.length_squared() < 1e-8f) {
		perp = Vector3(0.0f, 1.0f, 0.0f) - dir * dir.y;
	}
	perp.normalize();
	const float ca = std::clamp((l1 * l1 + dc * dc - l2 * l2) / (2.0f * l1 * dc), -1.0f, 1.0f);
	const float sa = std::sqrt(std::max(0.0f, 1.0f - ca * ca));
	joelho = a + dir * (ca * l1) + perp * (sa * l1);
}

// Um osso de `a` para `b`: +Z ao longo do osso, +Y para o `polo`, na escala `s`.
Transform3D seg(const Vector3 &a, const Vector3 &b, const Vector3 &polo, float s) {
	Vector3 z = b - a;
	const float l = z.length();
	z = l > 1e-6f ? z / l : Vector3(0.0f, 0.0f, 1.0f);
	Vector3 y = polo - z * polo.dot(z);
	if (y.length_squared() < 1e-8f) {
		y = Vector3(0.0f, 1.0f, 0.0f) - z * z.y;
	}
	if (y.length_squared() < 1e-8f) {
		y = Vector3(1.0f, 0.0f, 0.0f);
	}
	y.normalize();
	const Vector3 x = y.cross(z);
	Basis bs;
	bs.set_column(0, x * s);
	bs.set_column(1, y * s);
	bs.set_column(2, z * s);
	return Transform3D(bs, a);
}

Basis giro(float rumo, float inclina, float rola) {
	return Basis(Vector3(0.0f, 1.0f, 0.0f), rumo) * Basis(Vector3(1.0f, 0.0f, 0.0f), -inclina) * Basis(Vector3(0.0f, 0.0f, 1.0f), rola);
}

} // namespace

// ------------------------------------------------------------------ montagem

void Enxame::definir_corpo(int esp, const Dictionary &d) {
	ERR_FAIL_INDEX(esp, ESPECIES);
	Corpo c;
	c.escala = float(d.get("escala", 1.0));
	c.tamanho = float(d.get("tamanho", 1.0));
	c.altura = float(d.get("altura", 1.0));
	c.raio = float(d.get("raio", 0.5));
	c.voa = bool(d.get("voa", false));
	c.cauda = float(d.get("cauda", 0.0));
	c.cabeca = v3(d.get("cabeca", Array()));
	c.abdomen = v3(d.get("abdomen", Array()));
	c.tem_boca = d.has("boca");
	c.boca = c.tem_boca ? v3(d.get("boca", Array())) : Vector3();
	const Array rb = d.get("rabo", Array());
	c.n_rabo = std::min(int(rb.size()), 3);
	const Array ra = d.get("rabo_base", Array());
	for (int k = 0; k < c.n_rabo; k++) {
		c.rabo[k] = v3(rb[k]);
		const Array b = k < ra.size() ? Array(ra[k]) : Array();
		if (b.size() >= 9) {
			for (int col = 0; col < 3; col++) {
				c.rabo_b[k].set_column(col, Vector3(float(b[col * 3]), float(b[col * 3 + 1]), float(b[col * 3 + 2])));
			}
		}
	}
	c.rabo_balanco = float(d.get("rabo_balanco", 0.0));
	const Array md = d.get("mandibulas", Array());
	for (int k = 0; k < 2 && k < md.size(); k++) {
		c.mand[k] = v3(md[k]);
	}
	const Array pernas = d.get("pernas", Array());
	for (int k = 0; k < pernas.size(); k++) {
		const Dictionary p = pernas[k];
		const int par = std::clamp(int(p.get("par", k)), 0, 2);
		for (int lado = 0; lado < 2 && int(c.pernas.size()) < PERNAS_MAX; lado++) {
			const float l = lado == 0 ? 1.0f : -1.0f;
			Perna pp;
			pp.quadril = espelho(v3(p["quadril"]), l);
			pp.pe = espelho(v3(p["pe"]), l);
			pp.polo = espelho(v3(p["polo"]), l);
			pp.l1 = float(p["l1"]);
			pp.l2 = float(p["l2"]);
			pp.coxa = P_COXA0 + 2 * par;
			pp.canela = P_CANELA0 + 2 * par;
			pp.grupo = (par + lado) % 2; // em diagonal: o par da frente de um lado com o de trás do outro
			c.pernas.push_back(pp);
		}
	}
	const Dictionary b = d.get("bracos", Dictionary());
	if (!b.is_empty()) {
		for (int lado = 0; lado < 2; lado++) {
			const float l = lado == 0 ? 1.0f : -1.0f;
			Braco bb;
			bb.lado = l;
			bb.ombro = espelho(v3(b["ombro"]), l);
			bb.guarda = espelho(v3(b["guarda"]), l);
			bb.golpe = espelho(v3(b["golpe"]), l);
			bb.erguida = espelho(v3(b["erguida"]), l);
			bb.polo = espelho(v3(b["polo"]), l);
			bb.l1 = float(b["l1"]);
			bb.l2 = float(b["l2"]);
			c.bracos.push_back(bb);
		}
	}
	const Array asas = d.get("asas", Array());
	for (int k = 0; k < asas.size(); k++) {
		const Dictionary a = asas[k];
		for (int lado = 0; lado < 2; lado++) {
			const float l = lado == 0 ? 1.0f : -1.0f;
			Asa aa;
			aa.lado = l;
			aa.base = espelho(v3(a["base"]), l);
			aa.dir = espelho(v3(a["dir"]), l).normalized();
			aa.comp = float(a["comp"]);
			aa.fase = float(a.get("fase", 0.0));
			c.asas.push_back(aa);
		}
	}
	c.ok = true;
	corpos_[esp] = c;
	Especie &e = especies_[esp];
	e.escala = c.escala;
	e.raio = c.raio * c.escala;
	e.centro = c.voa ? 0.0f : c.altura * c.escala;
}

int Enxame::indice_peca(const String &peca) {
	for (int k = 0; k < P_PECAS; k++) {
		if (peca == String(NOMES_PECA[k])) {
			return k;
		}
	}
	return -1;
}

void Enxame::ligar_malha(int esp, const String &peca, const RID &multimesh, int capacidade, int teto) {
	ERR_FAIL_INDEX(esp, ESPECIES);
	const int k = indice_peca(peca);
	if (k < 0) {
		ERR_PRINT(String("Enxame: peça desconhecida: ") + peca);
		return;
	}
	Saida &s = saidas_[esp][k];
	s.rid = multimesh;
	s.cap = std::max(0, capacidade);
	s.teto = std::max(s.cap, teto);
	s.avisou = false;
	s.buf.resize(s.cap * BUF);
	s.buf.fill(0.0f);
	s.n = 0;
	s.aloc = 0;
	s.folga = 0;
	reservar(s, tamanho_reserva(0, s.cap)); // o GDScript reservou o espaço todo: começa pequeno
}

int Enxame::desenhados_peca(int esp, const String &peca) const {
	const int k = indice_peca(peca);
	return (esp >= 0 && esp < ESPECIES && k >= 0) ? saidas_[esp][k].n : 0;
}

int Enxame::capacidade_peca(int esp, const String &peca) const {
	const int k = indice_peca(peca);
	return (esp >= 0 && esp < ESPECIES && k >= 0) ? saidas_[esp][k].cap : 0;
}

int Enxame::tirar_cortes() {
	const int c = cortes_;
	cortes_ = 0;
	return c;
}

// Reserva `quantas` instâncias no MultiMesh (o RenderingServer refaz o buffer na placa de vídeo).
void Enxame::reservar(Saida &s, int quantas) {
	if (!s.rid.is_valid() || quantas == s.aloc) {
		return;
	}
	RenderingServer *rs = RenderingServer::get_singleton();
	rs->multimesh_allocate_data(s.rid, quantas, RenderingServer::MULTIMESH_TRANSFORM_3D, true, true);
	rs->multimesh_set_visible_instances(s.rid, 0);
	s.aloc = quantas;
	s.envio.resize(quantas * BUF);
	s.envio.fill(0.0f);
	s.folga = 0;
	s.vazio = true;
}

void Enxame::escrever_peca(int esp, int peca, const Transform3D &t, float c0, float c1, float c2, float c3) {
	Saida &s = saidas_[esp][peca];
	if (!s.rid.is_valid()) {
		return; // a espécie não tem essa peça (o corredor dele não tem mandíbulas soltas, relatório §264)
	}
	if (s.n >= s.cap) {
		// passou do CABE da espécie (doc §88, a C5): a peça dobra até o teto, que nenhuma horda alcança (todos os
		// vivos do C++ de uma espécie só). Antes, o bicho a mais mordia sem aparecer.
		if (s.cap >= s.teto) {
			cortes_++;
			if (!s.avisou) {
				s.avisou = true;
				WARN_PRINT(String::utf8("Enxame: a espécie ") + String::num_int64(esp) + String::utf8(" passou do teto da peça ") +
						NOMES_PECA[peca] + " (" + String::num_int64(s.teto) + String::utf8("): as cópias a mais não aparecem"));
			}
			return;
		}
		const int de = s.cap;
		s.cap = std::min(s.teto, std::max(s.cap * 2, ALOC_MIN));
		s.buf.resize(s.cap * BUF);
		if (peca == P_TORAX || peca == P_CARCACA) { // uma linha por espécie (e outra para as carcaças), não por peça
			UtilityFunctions::print(String::utf8("ENXAME: a espécie ") + String::num_int64(esp) +
					(peca == P_TORAX ? String::utf8(" passou de ") : String::utf8(" passou de carcaças: ")) +
					String::num_int64(de) + String::utf8(", agora cabem ") + String::num_int64(s.cap));
		}
	}
	float *o = s.buf.ptrw() + (s.n++) * BUF;
	const Basis &b = t.basis;
	for (int r = 0; r < 3; r++) {
		o[r * 4 + 0] = b.rows[r][0];
		o[r * 4 + 1] = b.rows[r][1];
		o[r * 4 + 2] = b.rows[r][2];
		o[r * 4 + 3] = t.origin[r];
	}
	o[12] = o[13] = o[14] = o[15] = 1.0f;
	o[16] = c0;
	o[17] = c1;
	o[18] = c2;
	o[19] = c3;
}

// ------------------------------------------------------------------ desenho

// Interpola entre o tick anterior e este (alfa de 0 a 1), monta cada bicho e escreve os buffers. Dado livre do
// shader: (golpe levado 0..1, elite 0/1, morto 0/1, tom 0..1).
void Enxame::desenhar(float alfa, const Vector3 &camera, float dt) {
	const double t0 = agora_ms_c();
	dt = std::clamp(dt, 0.0f, 0.1f);
	tempo_ += dt;
	for (int e = 0; e < ESPECIES; e++) {
		for (int k = 0; k < P_PECAS; k++) {
			saidas_[e][k].n = 0;
		}
	}
	n_desenho_ = 0;
	for (int i = 0; i < n_; i++) {
		if (vivo_[i]) {
			desenhar_corpo(i, alfa, dt);
		}
	}
	for (const Carcaca &c : carc_) {
		if (c.idade >= carc_vida_) {
			continue;
		}
		const int e = std::clamp(c.esp, 0, ESPECIES - 1);
		// o tamanho da espécie também (o TAMANHO do enxame_no.gd; relatório §264): a malha da carcaça já vem na escala
		// do esqueleto, mas sem o TAMANHO, e saía menor que o bicho vivo (o corredor dele, 2,2 vezes, morria pela metade)
		const float esc = c.esc * corpos_[e].tamanho;
		// Nos últimos 8 s a carcaça afunda no chão.
		const float afunda = std::max(0.0f, c.idade - (carc_vida_ - 8.0f)) / 8.0f;
		// a queda e o debater (doc §112, a H3): no ar, gira; pousada, volta à pose (o `rol` some em 0,2 s) e treme
		// por 1 s, cada vez menos
		float rol = 0.0f, pit = 0.0f, y = c.y - afunda * 0.8f * esc;
		if (c.cai) {
			rol = c.rol;
			y = c.ay;
		} else if (c.pousou >= 0.0f && c.idade - c.pousou < 1.2f) {
			const float t = c.idade - c.pousou;
			const float k = std::exp(-t * 3.0f);
			rol = c.rol * std::exp(-t * 14.0f) + 0.16f * k * std::sin(t * 31.0f + c.tom * 9.0f);
			pit = 0.12f * k * std::sin(t * 23.0f + 1.3f);
		}
		Basis b = Basis(Vector3(0.0f, 1.0f, 0.0f), c.head);
		if (rol != 0.0f || pit != 0.0f) {
			b = b * Basis(Vector3(0.0f, 0.0f, 1.0f), rol) * Basis(Vector3(1.0f, 0.0f, 0.0f), pit);
		}
		b = b.scaled(Vector3(esc, esc, esc));
		// a queimada: o dado livre .x diz o quanto (as brasas apagam em 6 s)
		const float queima = c.morte == MORTE_QUEIMA ? 0.5f + 0.5f * std::max(0.0f, 1.0f - c.idade / 6.0f) : 0.0f;
		escrever_peca(e, P_CARCACA, Transform3D(b, Vector3(c.x, y, c.z)), queima, 0.0f, 1.0f, c.tom);
	}
	RenderingServer *rs = RenderingServer::get_singleton();
	for (int e = 0; e < ESPECIES; e++) {
		for (int k = 0; k < P_PECAS; k++) {
			Saida &s = saidas_[e][k];
			if (!s.rid.is_valid() || s.cap <= 0 || (s.n == 0 && s.vazio)) {
				continue;
			}
			if (s.n > 0) {
				// cresce na hora; encolhe só depois de um tempo com bem menos (a horda vai e volta em ondas)
				if (s.n > s.aloc) {
					reservar(s, tamanho_reserva(s.n, s.cap));
				} else if (s.n * 4 < s.aloc && s.aloc > ALOC_MIN) {
					if (++s.folga > ALOC_ENCOLHE) {
						reservar(s, tamanho_reserva(s.n, s.cap));
					}
				} else {
					s.folga = 0;
				}
				memcpy(s.envio.ptrw(), s.buf.ptr(), size_t(s.n) * BUF * sizeof(float));
				rs->multimesh_set_buffer(s.rid, s.envio);
			}
			s.vazio = s.n == 0;
			rs->multimesh_set_visible_instances(s.rid, s.n);
		}
	}
	(void)camera;
	ms_desenho_ = float(agora_ms_c() - t0);
}

// De onde sai o cuspe do bicho `i` em (x, y, z) (y no chão): a boca do esqueleto, virada pelo rumo e na escala dele
// (o cano do cuspidor, relatório §257); sem boca, 0,6 m acima do centro, como antes.
Vector3 Enxame::saida_cuspe(int i, float x, float y, float z) const {
	const Corpo &cp = corpos_[esp_[i]];
	const Especie &e = especies_[esp_[i]];
	const float yc = y + e.centro * esc_[i];
	if (!cp.ok || !cp.tem_boca) {
		return Vector3(x, yc + 0.6f, z);
	}
	const float s = cp.escala * esc_[i];
	const float sh = std::sin(head_[i]), ch = std::cos(head_[i]);
	const Vector3 b = cp.boca * s;
	return Vector3(x + sh * b.z + ch * b.x, yc + b.y, z + ch * b.z - sh * b.x);
}

void Enxame::desenhar_corpo(int i, float alfa, float dt) {
	const int esp = esp_[i];
	const Corpo &cp = corpos_[esp];
	if (!cp.ok || est_[i] == TUNEL) {
		return; // o escavador embaixo da terra não aparece (doc §76)
	}
	n_desenho_++;
	const float s = cp.escala * esc_[i];
	const float tom = tom_[i];
	const uint8_t est = est_[i];

	// a posição, interpolada (quem está grudado vai em cima da presa de agora)
	float x, y, z, h;
	if (est == PRESO && presa_[i] < n_presas_) {
		const Presa &pr = presas_[presa_[i]];
		x = pr.pos.x + offx_[i];
		y = pr.pos.y + offy_[i];
		z = pr.pos.z + offz_[i];
		h = head_[i];
	} else {
		x = ox_[i] + (px_[i] - ox_[i]) * alfa;
		y = oy_[i] + (py_[i] - oy_[i]) * alfa;
		z = oz_[i] + (pz_[i] - oz_[i]) * alfa;
		h = ohead_[i] + ang_dif_c(ohead_[i], head_[i]) * alfa;
	}
	const float ivt = 1.0f / std::max(1e-3f, tick_dt_);
	const float vxw = (px_[i] - ox_[i]) * ivt, vyw = (py_[i] - oy_[i]) * ivt, vzw = (pz_[i] - oz_[i]) * ivt;
	const float vel = std::sqrt(vxw * vxw + vzw * vzw);
	const bool chao = !cp.voa && (est == ANDA || est == RECUA);
	const float sh = std::sin(h), ch = std::cos(h);
	const Vector3 frente(sh, 0.0f, ch), esquerda(ch, 0.0f, -sh);

	// o golpe: o C++ marca o começo em `bate_`; aqui ele corre a cada quadro
	if (bate_[i] > 0.5f) {
		an_bate_[i] = 1.0f;
		bate_[i] = 0.0f;
	}
	an_bate_[i] = std::max(0.0f, an_bate_[i] - dt / BATE_DUR);
	float f_arma = 0.0f, f_golpe = 0.0f;
	if (an_bate_[i] > 0.0f) {
		const float t = 1.0f - an_bate_[i];
		f_arma = t < 0.45f ? suave(t / 0.45f) : 1.0f - suave((t - 0.45f) / 0.12f);
		f_golpe = t < 0.45f ? 0.0f : (t < 0.6f ? suave((t - 0.45f) / 0.15f) : 1.0f - suave((t - 0.6f) / 0.4f));
	}
	const bool cavando = est == CAVA || est == SAI;
	if (cavando) {
		// as pás jogam a terra, sem parar (doc §76)
		f_golpe = 0.5f + 0.5f * std::sin(tempo_ * 11.0f + tom * 9.0f);
		f_arma = 0.0f;
	}
	// empinar: esperando a onda, de vez em quando, para ameaçar; e armando o golpe
	float erg_alvo = f_arma;
	if (modo_[i] == ESPERA && est == ANDA && std::sin(tempo_ * 0.55f + tom * 40.0f) > 0.82f) {
		erg_alvo = std::max(erg_alvo, 1.0f);
	}
	an_erg_[i] += (erg_alvo - an_erg_[i]) * std::min(1.0f, dt * (erg_alvo > an_erg_[i] ? 7.0f : 3.0f));
	const float erg = an_erg_[i];

	// o corpo: a altura, a ladeira e o balanço
	float pit = 0.0f, rol = 0.0f, base_y;
	if (chao) {
		const float L = 0.9f * s, W = 0.7f * s;
		const float hf = altura(x + frente.x * L, z + frente.z * L), hb = altura(x - frente.x * L, z - frente.z * L);
		const float hl = altura(x + esquerda.x * W, z + esquerda.z * W), hr = altura(x - esquerda.x * W, z - esquerda.z * W);
		pit = std::atan2(hf - hb, 2.0f * L);
		rol = std::atan2(hl - hr, 2.0f * W);
		base_y = std::max(altura(x, z), (hf + hb) * 0.5f) + cp.altura * s;
	} else if (cp.voa) {
		base_y = y;
		pit = -std::atan2(vyw, std::max(1.0f, vel)) * 0.7f;
	} else if (cavando) {
		// de cabeça para baixo entrando, de cabeça para cima saindo
		base_y = y + cp.altura * s;
		pit = est == CAVA ? -0.75f : 0.55f;
	} else {
		base_y = y + cp.altura * s * 0.75f; // no ar (bote, salto, tonto) ou grudado
	}
	if (!pok_[i]) {
		an_y_[i] = base_y;
		an_pit_[i] = pit;
		an_rol_[i] = rol;
	}
	const float k_suave = std::min(1.0f, dt * 10.0f);
	an_y_[i] += (base_y - an_y_[i]) * (chao ? k_suave : 1.0f);
	an_pit_[i] += (pit - an_pit_[i]) * k_suave;
	an_rol_[i] += (rol - an_rol_[i]) * k_suave;
	const float fase = ofase_[i] + (fase_[i] - ofase_[i]) * alfa;
	const float bob = chao ? -0.045f * s * std::fabs(std::sin(fase * 2.0f * PI_C)) * std::min(1.0f, vel * 0.5f) : 0.0f;
	const float tonto = est == ATORDOADO ? tempo_ * 9.0f : 0.0f;
	// o tranco do acerto (doc §110, a H2): o corpo empina para trás, recua um palmo e treme, pelo dano (o `golpe_`,
	// de 0,5 a 1, cai 4 por segundo)
	const float g = golpe_[i];
	const float treme = g > 0.0f ? 0.12f * g * std::sin(tempo_ * 70.0f + float(i)) : 0.0f;
	const float inclina = an_pit_[i] + 0.38f * erg - 0.22f * f_golpe + 0.3f * g;
	const Basis B = giro(h, inclina, an_rol_[i] + tonto + treme);
	const Vector3 O = Vector3(x, an_y_[i] + bob + 0.12f * s * erg, z) + frente * (0.28f * s * f_golpe - 0.14f * s * g);
	const Transform3D cs(B.scaled(Vector3(s, s, s)), O);
	const float flash = golpe_[i], fe = elite_[i] ? 1.0f : 0.0f; // o dado livre .y: a elite (doc §78)

	escrever_peca(esp, P_TORAX, cs, flash, fe, 0.0f, tom);
	// a cabeça olha a presa (até uns 35° para o lado)
	float olhar_alvo = 0.0f;
	if (atac_[i] || est == PRESO) {
		const int p = presa_[i];
		if (p < n_presas_) {
			olhar_alvo = std::clamp(ang_dif_c(h, std::atan2(presas_[p].pos.x - x, presas_[p].pos.z - z)), -0.6f, 0.6f);
		}
	} else {
		olhar_alvo = 0.35f * std::sin(tempo_ * 0.7f + tom * 30.0f) * (vel < 0.5f ? 1.0f : 0.3f);
	}
	an_olhar_[i] += (olhar_alvo - an_olhar_[i]) * std::min(1.0f, dt * 5.0f);
	const Basis Rc = Basis(Vector3(0.0f, 1.0f, 0.0f), an_olhar_[i]) * Basis(Vector3(1.0f, 0.0f, 0.0f), -0.12f - 0.35f * erg + 0.3f * f_golpe);
	const Transform3D cab = cs * Transform3D(Rc, cp.cabeca);
	escrever_peca(esp, P_CABECA, cab, flash, fe, 0.0f, tom);
	// as mandíbulas mastigam o ar; abrem de vez armando o golpe
	float boca_alvo = 0.25f + 0.2f * std::sin(tempo_ * 9.0f + tom * 17.0f) * std::sin(tempo_ * 1.3f + tom * 5.0f);
	boca_alvo = std::max(boca_alvo, f_arma * 1.0f);
	if (f_golpe > 0.3f || est == PRESO) {
		boca_alvo = 0.05f + 0.5f * std::fabs(std::sin(tempo_ * 14.0f));
	}
	an_boca_[i] += (boca_alvo - an_boca_[i]) * std::min(1.0f, dt * 12.0f);
	const float boca = an_boca_[i];
	escrever_peca(esp, P_MAND_E, cab * Transform3D(Basis(Vector3(0.0f, 1.0f, 0.0f), boca * 0.6f), cp.mand[0] - cp.cabeca), flash, fe, 0.0f, tom);
	escrever_peca(esp, P_MAND_D, cab * Transform3D(Basis(Vector3(0.0f, 1.0f, 0.0f), -boca * 0.6f), cp.mand[1] - cp.cabeca), flash, fe, 0.0f, tom);
	// o abdome balança com o passo e levanta quando empina; a cauda do ferrão recua armando e gira inteira para a
	// frente no golpe, por cima do corpo
	const float balanco = 0.07f * std::sin(fase * 2.0f * PI_C) * std::min(1.0f, vel * 0.4f) + 0.04f * std::sin(tempo_ * 1.1f + tom * 9.0f);
	// a vespa-bomba no mergulho (doc §76): o saco dobra para a frente, por baixo do corpo
	const float dobra_alvo = (cp.voa && voo_[i] == 1) ? 1.0f : 0.0f;
	an_dobra_[i] += (dobra_alvo - an_dobra_[i]) * std::min(1.0f, dt * 4.0f);
	const float pica = cp.cauda * (f_golpe - 0.35f * f_arma + an_dobra_[i]);
	const Basis Ra = Basis(Vector3(0.0f, 1.0f, 0.0f), balanco) * Basis(Vector3(1.0f, 0.0f, 0.0f), 0.06f + 0.3f * erg + pica);
	const Transform3D ta = cs * Transform3D(Ra, cp.abdomen);
	escrever_peca(esp, P_ABDOMEN, ta, flash, fe, 0.0f, tom);
	// a cauda em juntas (relatório §263): cada pedaço gira na junta dele, em cima do anterior. No andar balança de
	// lado em onda (cada pedaço atrasado do anterior); parado, devagar; armando, recua; no golpe, curva para a frente
	// por cima do corpo
	if (cp.n_rabo > 0) {
		Transform3D tr = ta;
		Vector3 ant;
		Basis b_ant;
		const float anda = std::min(1.0f, vel * 0.5f);
		for (int k = 0; k < cp.n_rabo; k++) {
			const float onda = fase * 2.0f * PI_C - 0.9f * float(k);
			const float lento = tempo_ * 1.3f + tom * 7.0f - 0.7f * float(k);
			// de lado: em volta do Y da peça (o X dela é o lado do bicho); para a frente: em volta do X
			const float giro = cp.rabo_balanco * (anda * std::sin(onda) + (1.0f - anda) * 0.45f * std::sin(lento));
			const float curva = 0.05f * anda * std::sin(2.0f * onda) + 0.3f * f_golpe - 0.12f * f_arma + 0.06f * erg;
			const Basis inv = b_ant.transposed();
			const Basis r = inv * cp.rabo_b[k] * Basis(Vector3(0.0f, 1.0f, 0.0f), giro) * Basis(Vector3(1.0f, 0.0f, 0.0f), curva);
			tr = tr * Transform3D(r, inv.xform(cp.rabo[k] - ant));
			ant = cp.rabo[k];
			b_ant = cp.rabo_b[k];
			escrever_peca(esp, P_CAUDA0 + k, tr, flash, fe, 0.0f, tom);
		}
	}

	// as patas
	const Vector3 lead = Vector3(vxw, 0.0f, vzw) * 0.22f;
	const float lead_l = lead.length();
	const Vector3 lead_c = lead_l > 0.7f * s ? lead * (0.7f * s / lead_l) : lead;
	const float dur = std::clamp(0.3f - vel * 0.025f, 0.12f, 0.3f);
	const float ergue_pe = 0.2f * s + vel * 0.02f;
	const int np = int(cp.pernas.size());
	float *pe = &pe_[size_t(i) * PERNAS_MAX * 3];
	float *de = &pde_[size_t(i) * PERNAS_MAX * 3];
	float *para = &ppara_[size_t(i) * PERNAS_MAX * 3];
	float *pt = &pt_[size_t(i) * PERNAS_MAX];
	for (int k = 0; k < np; k++) {
		const Perna &pp = cp.pernas[k];
		const Vector3 hip = cs.xform(pp.quadril);
		const Vector3 polo = B.xform(pp.polo);
		Vector3 foot;
		if (chao) {
			Vector3 home = Vector3(x, 0.0f, z) + Basis(Vector3(0.0f, 1.0f, 0.0f), h).xform(pp.pe * s) + lead_c;
			home.y = altura(home.x, home.z);
			if (!pok_[i]) {
				pe[k * 3] = home.x;
				pe[k * 3 + 1] = home.y;
				pe[k * 3 + 2] = home.z;
				pt[k] = -1.0f;
			}
			if (pt[k] >= 0.0f) {
				pt[k] += dt / dur;
				if (pt[k] >= 1.0f) {
					pt[k] = -1.0f;
					pe[k * 3] = para[k * 3];
					pe[k * 3 + 1] = altura(para[k * 3], para[k * 3 + 2]);
					pe[k * 3 + 2] = para[k * 3 + 2];
				}
			} else {
				const float ddx = pe[k * 3] - home.x, ddz = pe[k * 3 + 2] - home.z;
				const float dist = std::sqrt(ddx * ddx + ddz * ddz);
				const float limiar = (pp.l1 + pp.l2) * 0.16f * s;
				bool livre = true;
				for (int q = 0; q < np; q++) {
					if (cp.pernas[q].grupo != pp.grupo && pt[q] >= 0.0f) {
						livre = false;
						break;
					}
				}
				if ((dist > limiar && livre) || dist > limiar * 2.6f) {
					pt[k] = 0.0f;
					for (int c = 0; c < 3; c++) {
						de[k * 3 + c] = pe[k * 3 + c];
					}
					const Vector3 vai = home + lead_c * 0.6f;
					para[k * 3] = vai.x;
					para[k * 3 + 1] = altura(vai.x, vai.z);
					para[k * 3 + 2] = vai.z;
				}
			}
			if (pt[k] >= 0.0f) {
				const float t = suave(pt[k]);
				foot = Vector3(de[k * 3], de[k * 3 + 1], de[k * 3 + 2]).lerp(Vector3(para[k * 3], para[k * 3 + 1], para[k * 3 + 2]), t);
				foot.y += std::sin(pt[k] * PI_C) * ergue_pe;
			} else {
				foot = Vector3(pe[k * 3], pe[k * 3 + 1], pe[k * 3 + 2]);
			}
		} else if (cp.voa) {
			foot = cs.xform(pp.pe + Vector3(0.0f, 0.05f * std::sin(tempo_ * 3.0f + k), 0.0f));
		} else {
			// no ar ou grudado: as patas encolhem e se abrem
			foot = cs.xform(pp.quadril + (pp.pe - pp.quadril) * Vector3(0.8f, 0.45f, 0.8f));
		}
		Vector3 joelho, perp;
		ik2(hip, foot, pp.l1 * s, pp.l2 * s, polo, joelho, perp);
		escrever_peca(esp, pp.coxa, seg(hip, joelho, perp, s), flash, fe, 0.0f, tom);
		Vector3 dirc = foot - joelho;
		dirc = dirc.length_squared() > 1e-8f ? dirc.normalized() : Vector3(0.0f, -1.0f, 0.0f);
		escrever_peca(esp, pp.canela, seg(joelho, joelho + dirc * (pp.l2 * s), perp, s), flash, fe, 0.0f, tom);
	}
	pok_[i] = chao ? 1 : 0;

	// as foices: em guarda balançando; armam para cima e descem na presa
	for (const Braco &b : cp.bracos) {
		const float vai = std::sin(tempo_ * 2.1f + tom * 11.0f + b.lado) * 0.06f;
		Vector3 alvo = b.guarda + Vector3(0.0f, vai, vai * 0.5f);
		alvo = alvo.lerp(b.erguida, erg * (1.0f - f_golpe));
		alvo = alvo.lerp(b.golpe, f_golpe);
		if (est == PRESO || est == BOTE) {
			alvo = b.golpe;
		}
		const Vector3 ow = cs.xform(b.ombro);
		const Vector3 aw = cs.xform(alvo);
		Vector3 cot, perp;
		ik2(ow, aw, b.l1 * s, b.l2 * s, B.xform(b.polo), cot, perp);
		escrever_peca(esp, P_BRACO, seg(ow, cot, perp, s), flash, fe, 0.0f, tom);
		Vector3 d = aw - cot;
		d = d.length_squared() > 1e-8f ? d.normalized() : Vector3(0.0f, 0.0f, 1.0f);
		escrever_peca(esp, P_FOICE, seg(cot, cot + d * (b.l2 * s), perp, s), flash, fe, 0.0f, tom);
	}
	// as asas batem rápido (no chão, tonto ou grudado, dobram)
	for (const Asa &a : cp.asas) {
		const bool batendo = cp.voa && est != ATORDOADO;
		const float bat = batendo ? std::sin(tempo_ * 46.0f + tom * 20.0f + a.fase * 6.28f) * 0.85f + 0.2f : -0.6f;
		const Vector3 d = Basis(Vector3(0.0f, 0.0f, 1.0f), a.lado * bat).xform(a.dir);
		const Vector3 bw = cs.xform(a.base);
		const Vector3 wd = B.xform(d).normalized();
		escrever_peca(esp, P_ASA, seg(bw, bw + wd * (a.comp * s), B.xform(Vector3(0.0f, 1.0f, 0.0f)), s), flash, fe, 0.0f, tom);
	}
}
