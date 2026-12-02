// O enxame (doc §20): a simulação de milhares de insetos, fora do GDScript.
// Os dados ficam em arrays contínuos (um por campo), sem um objeto por inseto. O GDScript chama `passo` a
// 20 por segundo e `desenhar` a cada quadro; o desenho vai direto para os MultiMesh pelo RenderingServer.
#pragma once

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/dictionary.hpp>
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

	// ---- horda ----
	void soltar(int quantidade, const Vector3 &centro, float raio, int especie);
	void limpar();

	// ---- simulação ----
	void passo(float dt);

	// ---- dano ----
	int area(const Vector3 &centro, float raio, float dano);
	Dictionary segmento(const Vector3 &a, const Vector3 &b, float grossura, float dano);
	Vector3 primeiro(const Vector3 &a, const Vector3 &b, float grossura) const;
	int cone(const Vector3 &origem, const Vector3 &direcao, float angulo, float alcance, float dano);
	PackedInt32Array perto(const Vector3 &ponto, float raio, int maximo) const;
	Vector3 posicao(int i) const;

	// ---- eventos (lidos e zerados pelo GDScript) ----
	float tirar_dano_robo();
	float tirar_dano_alvo();

	// ---- desenho ----
	void ligar_desenho(const RID &perto, const RID &longe, const RID &carcacas, float dist_lod);
	void desenhar(float alfa, const Vector3 &camera);

	// ---- consultas e números ----
	float altura(float x, float z) const;
	int vivos() const { return vivos_; }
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
	struct Especie {
		float vida = 1.0f;
		float vel = 6.0f;
		float raio = 0.45f;
		float escala = 1.0f;
		float mordida = 1.0f;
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

	// tamanho
	int max_ = 0;
	int n_ = 0; // vagas em uso (vivos e mortos ainda não compactados)
	int vivos_ = 0;

	// os insetos, um array por campo
	std::vector<float> px_, py_, pz_; // posição deste tick
	std::vector<float> ox_, oy_, oz_; // posição do tick anterior (para interpolar)
	std::vector<float> vx_, vz_;
	std::vector<float> head_, ohead_; // rumo (rad) agora e antes
	std::vector<float> fase_, ofase_; // fase das patas (voltas)
	std::vector<float> vida_, golpe_, mord_, tom_, esc_;
	std::vector<uint8_t> esp_, vivo_;

	Especie especies_[ESPECIES];

	// chão e campo de fluxo, na mesma grade
	float gx0_ = 0.0f, gz0_ = 0.0f, gp_ = 2.0f;
	int gnx_ = 0, gnz_ = 0;
	std::vector<float> alt_;
	std::vector<uint8_t> bloq_;
	std::vector<float> dist_, fdx_, fdz_;
	std::vector<Vector3> alvos_;
	bool campo_sujo_ = true;

	// hash espacial para vizinhos e consultas
	float hp_ = 1.5f;
	int hnx_ = 0, hnz_ = 0;
	std::vector<int> hini_, hord_;
	std::vector<int> hcel_;

	// o robô
	Vector3 robo_;
	bool robo_ar_ = false;
	float robo_raio_ = 0.45f; // metade da largura do robô (1,2 m de altura)
	bool tem_robo_ = false;
	float persegue_ = 22.0f;

	// eventos
	float dano_robo_ = 0.0f, dano_alvo_ = 0.0f;

	// fila de saída
	std::vector<Ordem> fila_;
	int por_passo_ = 400;

	// carcaças (anel)
	std::vector<Carcaca> carc_;
	int carc_prox_ = 0, carc_ativas_ = 0;
	float carc_vida_ = 45.0f;

	// desenho
	RID mm_perto_, mm_longe_, mm_carc_;
	int cap_perto_ = 0, cap_carc_ = 0;
	float dist_lod_ = 30.0f;
	PackedFloat32Array buf_perto_, buf_longe_, buf_carc_;
	int n_perto_ = 0, n_longe_ = 0;

	// números
	float ms_passo_ = 0.0f, ms_desenho_ = 0.0f, ms_campo_ = 0.0f;
	int mortos_ = 0;
	uint32_t rng_ = 0x9E3779B9u;

	// threads do movimento
	float tick_dt_ = 0.05f;
	int tick_ = 0;
	int lotes_ = 1;
	float dano_robo_lote_[LOTES] = {};
	float dano_alvo_lote_[LOTES] = {};
	void mover_lote(int lote);
	float ruido(int i, int salt) const;

	// ajudantes
	float sorte();
	int celula(float x, float z) const;
	bool bloqueado(float x, float z) const;
	void amostrar_campo(float x, float z, float &dx, float &dz) const;
	void calcular_campo();
	void montar_hash();
	int hcelula(float x, float z) const;
	void ferir(int i, float dano);
	int achar_no_segmento(const Vector3 &a, const Vector3 &b, float grossura, float &t_saida) const;
	void compactar();
	template <typename F>
	void na_caixa(float x0, float z0, float x1, float z1, F &&fn) const;
};

} // namespace godot
