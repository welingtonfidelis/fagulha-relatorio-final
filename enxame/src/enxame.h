// O enxame (doc §20): a simulação de milhares de insetos, fora do GDScript.
// Os dados ficam em arrays contínuos (um por campo), sem um objeto por inseto. O GDScript chama `passo` a
// 20 por segundo e `desenhar` a cada quadro; o desenho vai direto para os MultiMesh pelo RenderingServer.
#pragma once

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>
#include <godot_cpp/variant/rid.hpp>
#include <godot_cpp/variant/vector3.hpp>

#include <cstdint>
#include <vector>

namespace godot {

class Enxame : public RefCounted {
	GDCLASS(Enxame, RefCounted)

public:
	static constexpr int ESPECIES = 8;
	static constexpr int PASSO_BUF = 20; // floats por instância: transform 12 + cor 4 + dado livre 4
	static constexpr int LOTES = 16; // pedaços do movimento divididos entre as threads
	static constexpr int PRESAS_MAX = 32; // o robô e quem mais o enxame persegue (coletores, tropa)

	// Espécies da Etapa 1 (doc §12.1). Os números de partida ficam no construtor.
	static constexpr int CORREDOR = 0;
	static constexpr int SALTADOR = 1;
	static constexpr int ZUMBIDOR = 2;
	// Etapa 2 (estágio 2 do planeta).
	static constexpr int COURACADO = 3;
	static constexpr int CUSPIDOR = 4;

	// Tipos de estrutura: o saltador pula a parede; o alvo (o módulo) e o prédio, não.
	static constexpr int PAREDE = 0;
	static constexpr int ALVO = 1;
	static constexpr int PREDIO = 2;

	Enxame();

	// ---- montagem ----
	void configurar(int max_insetos, int max_perto, int max_carcacas);
	void definir_chao(float origem_x, float origem_z, float passo, int nx, int nz, const PackedFloat32Array &alturas);
	void bloquear(float x0, float z0, float x1, float z1, bool sim);
	void definir_alvos(const PackedVector3Array &pontos);
	void definir_especie(int esp, float vida, float velocidade, float raio, float escala, float mordida);
	void definir_robo(const Vector3 &pos, bool no_ar);
	void definir_raio_robo(float raio);
	void definir_perseguicao(float raio);
	void definir_presas(const PackedVector3Array &posicoes, const PackedFloat32Array &raios, const PackedByteArray &no_ar);

	// ---- estruturas (muros, portões, prédios, o módulo) ----
	int estrutura(float x0, float z0, float x1, float z1, float vida, int tipo);
	void remover_estrutura(int id);
	float vida_estrutura(int id) const;
	void definir_vida_estrutura(int id, float vida);
	PackedInt32Array estruturas_caidas();

	// ---- carcaças (a biomassa da §10) ----
	void definir_vida_carcaca(float segundos);
	Vector3 carcaca_perto(const Vector3 &ponto, float raio) const;
	int carcacas_em(const Vector3 &ponto, float raio) const;
	int recolher_carcacas(const Vector3 &ponto, float raio, int maximo);

	// ---- horda ----
	void soltar(int quantidade, const Vector3 &centro, float raio, int especie);
	void limpar();
	void recuar(const Vector3 &ponto);

	// ---- simulação ----
	void passo(float dt);

	// ---- dano ----
	int area(const Vector3 &centro, float raio, float dano);
	Dictionary segmento(const Vector3 &a, const Vector3 &b, float grossura, float dano);
	Vector3 primeiro(const Vector3 &a, const Vector3 &b, float grossura) const;
	int cone(const Vector3 &origem, const Vector3 &direcao, float angulo, float alcance, float dano);
	PackedVector3Array cadeia(const Vector3 &a, const Vector3 &b, float salto, int saltos, float dano);
	PackedInt32Array perto(const Vector3 &ponto, float raio, int maximo) const;
	Vector3 mais_perto(const Vector3 &ponto, float raio) const;
	int contar(const Vector3 &ponto, float raio) const;
	PackedInt32Array especies_perto(const Vector3 &ponto, float raio) const;
	int sacudir(int presa, float forca, float dano);
	int presos(int presa) const;
	Vector3 posicao(int i) const;

	// ---- eventos (lidos e zerados pelo GDScript) ----
	float tirar_dano_robo();
	float tirar_dano_alvo();
	PackedFloat32Array tirar_dano_presas();
	int tirar_saltos_muro();
	PackedFloat32Array tirar_acido_presas();
	PackedVector3Array tirar_respingos();
	PackedVector3Array cuspes() const;

	// ---- desenho ----
	void ligar_desenho(const RID &perto, const RID &longe, const RID &carcacas, float dist_lod);
	void ligar_desenho_especie(int esp, const RID &perto, const RID &longe, const RID &carcacas);
	void desenhar(float alfa, const Vector3 &camera);

	// ---- consultas e números ----
	float altura(float x, float z) const;
	int vivos() const { return vivos_; }
	int vivos_especie(int esp) const;
	int na_fila() const;
	int mortos() const { return mortos_; }
	int desenhados_perto() const { return n_perto_; }
	int desenhados_longe() const { return n_longe_; }
	int carcacas() const { return carc_ativas_; }
	float ms_passo() const { return ms_passo_; }
	float ms_desenho() const { return ms_desenho_; }
	float ms_campo() const { return ms_campo_; }

protected:
	static void _bind_methods();

private:
	// O que o inseto está fazendo.
	enum : uint8_t {
		ANDA = 0, // segue o campo, persegue a presa perto, morde
		BOTE = 1, // o saltador pulando numa presa
		PRESO = 2, // o saltador grudado numa presa, mordendo
		SALTO_MURO = 3, // o saltador pulando um muro
		ATORDOADO = 4, // sacudido para longe: cai e fica tonto
		RECUA = 5, // a horda acabou: volta para a borda e some
	};

	struct Especie {
		float vida = 1.0f;
		float vel = 6.0f;
		float raio = 0.45f;
		float escala = 1.0f;
		float mordida = 1.0f;
		bool voa = false;
		bool salta = false;
		float frente = 1.0f; // o dano que entra pela frente (o couraçado: a carapaça)
		float costas = 1.0f; // e pelas costas
		float estr = 1.0f; // quanto a mordida dele vale numa estrutura (o couraçado abre brecha)
		float biomassa = 1.0f; // o que a carcaça rende no digestor
		bool cospe = false; // o cuspidor
	};
	struct Cuspe {
		Vector3 p, v;
		float t = 0.0f, dur = 0.5f;
	};
	struct Ordem {
		int resta;
		Vector3 centro;
		float raio;
		int esp;
	};
	struct Carcaca {
		float x, y, z, head, esc, tom, idade;
		int esp;
	};
	struct Presa {
		Vector3 pos;
		float raio = 0.45f;
		bool ar = false;
	};
	struct Estrutura {
		int i0 = 0, j0 = 0, i1 = -1, j1 = -1;
		float vida = 0.0f, vida_max = 0.0f;
		int tipo = PAREDE;
		bool viva = false;
	};
	struct Grupo {
		RID perto, longe, carc;
		PackedFloat32Array bp, bl, bc;
		int np = 0, nl = 0, nc = 0;
	};

	// tamanho
	int max_ = 0;
	int n_ = 0; // vagas em uso (vivos e mortos ainda não compactados)
	int vivos_ = 0;

	// os insetos, um array por campo
	std::vector<float> px_, py_, pz_; // posição deste tick
	std::vector<float> ox_, oy_, oz_; // posição do tick anterior (para interpolar)
	std::vector<float> vx_, vy_, vz_;
	std::vector<float> head_, ohead_; // rumo (rad) agora e antes
	std::vector<float> fase_, ofase_; // fase das patas (voltas)
	std::vector<float> vida_, golpe_, mord_, tom_, esc_;
	std::vector<float> t_est_, espera_; // tempo no estado; espera até o próximo bote
	std::vector<float> offx_, offy_, offz_; // grudado: onde, em volta da presa; no salto: aonde vai
	std::vector<uint8_t> esp_, vivo_, est_, presa_;
	std::vector<int> mord_cel_; // célula da estrutura que mordeu neste tick (-1: nenhuma)

	Especie especies_[ESPECIES];

	// chão e campo de fluxo, na mesma grade
	float gx0_ = 0.0f, gz0_ = 0.0f, gp_ = 2.0f;
	int gnx_ = 0, gnz_ = 0;
	std::vector<float> alt_;
	std::vector<uint8_t> bloq_;
	std::vector<float> dist_, fdx_, fdz_;
	std::vector<Vector3> alvos_;
	bool campo_sujo_ = true;

	// estruturas: a célula aponta para a estrutura (-1: nenhuma)
	std::vector<int> estr_;
	std::vector<Estrutura> estruturas_;
	std::vector<int> caidas_;
	std::vector<int> mtick_; // tick em que a célula foi mordida pela última vez
	std::vector<uint16_t> mn_, pn_; // quem morde e quem empurra a célula no tick `mtick_` (o saltador lê para pular)
	float campo_t_ = 0.0f; // tempo desde o último campo
	bool vida_mudou_ = false;

	// hash espacial para vizinhos e consultas
	float hp_ = 1.5f;
	int hnx_ = 0, hnz_ = 0;
	std::vector<int> hini_, hord_;
	std::vector<int> hcel_;

	// as presas (a 0 é o robô)
	Presa presas_[PRESAS_MAX];
	int n_presas_ = 0;
	float robo_raio_ = 0.45f; // metade da largura do robô (1,2 m de altura)
	float persegue_ = 22.0f;
	float dano_presa_[PRESAS_MAX] = {};
	float acido_presa_[PRESAS_MAX] = {}; // a parte do dano que veio do ácido (corrói a blindagem)
	std::vector<Cuspe> cuspes_; // o ácido no ar
	std::vector<Vector3> respingos_; // onde o ácido caiu (o GDScript desenha e zera)
	std::vector<Cuspe> pedidos_lote_[LOTES]; // os cuspes pedidos por cada lote de threads
	int presos_n_[PRESAS_MAX] = {};

	// eventos
	float dano_alvo_ = 0.0f;
	int saltos_muro_ = 0;

	// fila de saída e recuo
	std::vector<Ordem> fila_;
	int por_passo_ = 400;
	Vector3 recua_;

	// carcaças (anel)
	std::vector<Carcaca> carc_;
	int carc_prox_ = 0, carc_ativas_ = 0;
	float carc_vida_ = 45.0f;

	// desenho
	std::vector<Grupo> grupos_;
	int grupo_de_[ESPECIES] = {};
	int cap_perto_ = 0, cap_carc_ = 0;
	float dist_lod_ = 30.0f;
	int n_perto_ = 0, n_longe_ = 0;

	// números
	float ms_passo_ = 0.0f, ms_desenho_ = 0.0f, ms_campo_ = 0.0f;
	int mortos_ = 0;
	uint32_t rng_ = 0x9E3779B9u;

	// threads do movimento
	float tick_dt_ = 0.05f;
	int tick_ = 0;
	int lotes_ = 1;
	float dano_presa_lote_[LOTES][PRESAS_MAX] = {};
	float dano_alvo_lote_[LOTES] = {};
	int saltos_lote_[LOTES] = {};
	void mover_lote(int lote);
	float ruido(int i, int salt) const;

	// ajudantes
	float sorte();
	int celula(float x, float z) const;
	bool bloqueado(float x, float z) const; // chão fechado ou estrutura
	int estrutura_em(float x, float z) const; // a célula de estrutura em (x, z), ou -1
	void amostrar_campo(float x, float z, float &dx, float &dz) const;
	void calcular_campo();
	void montar_hash();
	int hcelula(float x, float z) const;
	void ferir(int i, float dano);
	void tirar(int i); // some sem carcaça (o recuo)
	void derrubar(int e);
	void morder_estruturas(float dt);
	float couraca(int i, float sx, float sz) const;
	void lancar_cuspe(const Vector3 &de, const Vector3 &ate, std::vector<Cuspe> &saida) const;
	void mover_cuspes(float dt);
	int achar_no_segmento(const Vector3 &a, const Vector3 &b, float grossura, float &t_saida) const;
	void compactar();
	template <typename F>
	void na_caixa(float x0, float z0, float x1, float z1, F &&fn) const;
};

} // namespace godot
