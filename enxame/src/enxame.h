// O enxame (doc §20 e §28): a simulação dos insetos, fora do GDScript. Desde a §28 são dezenas a algumas centenas
// de bichos grandes, cada um montado peça por peça (o tórax, a cabeça, as mandíbulas, o abdome, as patas por IK
// com os pés presos no chão, as foices, as asas). Os dados ficam em arrays contínuos (um por campo), sem um
// objeto por inseto. O GDScript chama `passo` a 20 por segundo e `desenhar` a cada quadro; o desenho vai direto
// para os MultiMesh (um por peça e espécie) pelo RenderingServer.
#pragma once

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>
#include <godot_cpp/variant/rid.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/transform3d.hpp>
#include <godot_cpp/variant/vector3.hpp>

#include <cstdint>
#include <vector>

namespace godot {

class Enxame : public RefCounted {
	GDCLASS(Enxame, RefCounted)

public:
	static constexpr int ESPECIES = 10;
	static constexpr int PASSO_BUF = 20; // floats por instância: transform 12 + cor 4 + dado livre 4
	static constexpr int LOTES = 16; // pedaços do movimento divididos entre as threads
	static constexpr int PRESAS_MAX = 64; // o robô e quem mais o enxame persegue (coletores, tropa, máquinas; doc §83)
	// Sobe a cada mudança no C++ (ano, mês, dia e a vez no dia). O jogo confere ao abrir e avisa na tela se a
	// biblioteca for outra (doc §83): sem isso, uma .so velha rodava a regra velha calada.
	static constexpr int VERSAO = 2026121103;

	// Espécies da Etapa 1 (doc §12.1). Os números de partida ficam no construtor.
	static constexpr int CORREDOR = 0;
	static constexpr int SALTADOR = 1;
	static constexpr int ZUMBIDOR = 2;
	// Etapa 2 (estágio 2 do planeta).
	static constexpr int COURACADO = 3;
	static constexpr int CUSPIDOR = 4;
	// Os comuns da §29, para variar a mesma horda: o rastejador (pequeno, rápido, em matilha) e o ferrão (a cauda
	// em arco que pica de mais longe).
	static constexpr int RASTEJADOR = 5;
	static constexpr int FERRAO = 6;
	// O estágio 3 (doc §76): o escavador (G1, a toupeira) cava um túnel e sai dentro da base; o bombardeiro (B1, a
	// vespa-bomba) mergulha num prédio e estoura; a matriz (M1, a rainha-sacola) solta crias enquanto vive.
	static constexpr int ESCAVADOR = 7;
	static constexpr int BOMBARDEIRO = 8;
	static constexpr int MATRIZ = 9;

	// Tipos de estrutura: o saltador pula a parede; o alvo (o módulo) e o prédio, não.
	static constexpr int PAREDE = 0;
	static constexpr int ALVO = 1;
	static constexpr int PREDIO = 2;

	Enxame();
	~Enxame();

	// ---- montagem ----
	void configurar(int max_insetos, int max_carcacas);
	void definir_chao(float origem_x, float origem_z, float passo, int nx, int nz, const PackedFloat32Array &alturas);
	void bloquear(float x0, float z0, float x1, float z1, bool sim);
	void definir_alvos(const PackedVector3Array &pontos);
	void definir_especie(int esp, float vida, float velocidade, float raio, float escala, float mordida);
	void definir_robo(const Vector3 &pos, bool no_ar);
	void definir_raio_robo(float raio);
	void definir_perseguicao(float raio);
	int versao() const { return VERSAO; }
	int presas_max() const { return PRESAS_MAX; }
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
	PackedFloat32Array carcacas_perto(const Vector3 &ponto, float raio) const;
	int carcacas_em(const Vector3 &ponto, float raio) const;
	int recolher_carcacas(const Vector3 &ponto, float raio, int maximo);

	// ---- horda ----
	// Sem onda: quem sai vai direto ao ataque (os testes). Com `nova_onda` antes, a horda chega numa frente larga
	// (`soltar_frente`), espera fora do alcance das torres em volta da base e investe junta (doc §28).
	void soltar(int quantidade, const Vector3 &centro, float raio, int especie);
	int nova_onda(const Vector3 &de, int campo = 0);
	// ---- os caçadores (doc §73): um campo de fluxo a mais, até os prédios longe da base ----
	// O campo 0 é o da base (até o módulo). Cada campo de caça leva a `alvos` (os prédios barulhentos de um posto
	// ou de um grupo de prédios fora da base); a onda dele espera num arco a `raio` + a distância de espera de
	// `centro`. Sem alvo (todos caíram), o campo apaga e a onda dele vai para a base.
	int novo_campo(const PackedVector3Array &alvos, const Vector3 &centro, float raio);
	void definir_campo(int campo, const PackedVector3Array &alvos);
	void apagar_campos();
	int onda_campo(int onda) const; // o campo que a onda segue agora (0: a base)
	void soltar_frente(int quantidade, const Vector3 &centro, const Vector3 &lateral, float largura, float fundo, int especie);
	void soltar_ninho(int quantidade, const Vector3 &centro, float raio, int especie, float por_segundo);
	void soltar_guarda(int quantidade, const Vector3 &centro, float raio, int especie, int casa, float por_segundo);
	void guardas_investem();
	int guardas(int casa) const;
	int onda_estado(int onda) const; // 0 chegando, 1 esperando, 2 investindo, -1 não existe
	void investir(int onda);
	void definir_espera(float distancia, float tempo_max);
	int esperando() const;
	int atacantes(int presa) const;
	float raio_base() const { return raio_base_; }
	void limpar();
	void recuar(const Vector3 &ponto);

	// ---- simulação ----
	void passo(float dt);

	// ---- dano ----
	int area(const Vector3 &centro, float raio, float dano);
	Dictionary segmento(const Vector3 &a, const Vector3 &b, float grossura, float dano);
	Vector3 primeiro(const Vector3 &a, const Vector3 &b, float grossura) const;
	int cone(const Vector3 &origem, const Vector3 &direcao, float angulo, float alcance, float dano, bool fogo = false);
	PackedVector3Array cadeia(const Vector3 &a, const Vector3 &b, float salto, int saltos, float dano);
	PackedInt32Array perto(const Vector3 &ponto, float raio, int maximo) const;
	Vector3 mais_perto(const Vector3 &ponto, float raio) const;
	Vector3 mais_perto_voa(const Vector3 &ponto, float raio) const; // só quem voa (a torre antiaérea, doc §76)
	int contar(const Vector3 &ponto, float raio) const;
	Vector3 mais_denso(const Vector3 &ponto, float raio, float minimo, float area) const; // a torre pesada (doc §78)
	PackedInt32Array especies_perto(const Vector3 &ponto, float raio) const;
	int sacudir(int presa, float forca, float dano);
	int empurrar(const Vector3 &centro, float raio, float forca, float dano);
	int presos(int presa) const;
	Vector3 posicao(int i) const;
	int especie(int i) const; // a espécie do inseto `i` (-1 se não há)
	float rumo(int i) const; // para onde o inseto `i` está virado (rad; x = sin, z = cos)
	// As elites (doc §78): a parte dos comuns da horda que nasce elite (0 a 1), um inseto é elite?, e quantas vivas.
	void definir_elites(float fracao);
	bool elite(int i) const;
	int vivos_elite() const;

	// ---- eventos (lidos e zerados pelo GDScript) ----
	float tirar_dano_robo();
	float tirar_dano_alvo();
	PackedFloat32Array tirar_dano_presas();
	int tirar_saltos_muro();
	PackedFloat32Array tirar_acido_presas();
	PackedVector3Array tirar_respingos();
	PackedFloat32Array tirar_mortes();
	PackedVector3Array cuspes() const;
	// O estágio 3 (doc §76). Os eventos: 4 números cada (x, y, z, tipo), com o tipo 0 o estouro da vespa, 1 o
	// escavador entrando na terra, 2 saindo e 3 as crias caindo da matriz. Os túneis abertos: 10 números cada (id,
	// a saída x, y, z, quanto falta para o primeiro sair (negativo: há quanto tempo o buraco abriu), quantos ainda
	// estão embaixo, quantos já saíram, a entrada x, y, z).
	PackedFloat32Array tirar_eventos();
	PackedFloat32Array tuneis() const;
	int crias_total() const; // as crias ainda no saco das matrizes vivas
	int fugas() const { return fugas_; } // quantos presos já cavaram para sair (doc §90, a C1)

	// ---- corpos e desenho ----
	// O esqueleto de uma espécie (o `esqueletos.json` do `tools/insetos.py`) e o MultiMesh de cada peça dela.
	void definir_corpo(int esp, const Dictionary &esqueleto);
	// `capacidade` é o começo; a peça cresce (dobrando) até `teto` se mais bichos aparecerem (doc §88, a C5).
	void ligar_malha(int esp, const String &peca, const RID &multimesh, int capacidade, int teto = 0);
	int desenhados_peca(int esp, const String &peca) const; // quantas cópias da peça saíram no último desenho
	int capacidade_peca(int esp, const String &peca) const; // até quantas cabem agora
	int tirar_cortes(); // as cópias que não couberam nem no teto, desde a última chamada
	void desenhar(float alfa, const Vector3 &camera, float dt);

	// ---- consultas e números ----
	float altura(float x, float z) const;
	int vivos() const { return vivos_; }
	int vivos_especie(int esp) const;
	int na_fila() const;
	int mortos() const { return mortos_; }
	int desenhados() const { return n_desenho_; }
	int carcacas() const { return carc_ativas_; }
	float ms_passo() const { return ms_passo_; }
	float ms_desenho() const { return ms_desenho_; }
	float ms_campo() const { return ms_campo_; }

protected:
	static void _bind_methods();

private:
	// A parte da horda em que o inseto está (doc §28).
	enum : uint8_t {
		CHEGA = 0, // vai para o ponto dele no arco de espera, fora do alcance das torres
		ESPERA = 1, // rodeia ali, de frente para a base, até a onda investir
		INVESTE = 2, // segue o campo até o módulo, mordendo o que estiver no caminho
	};
	// O que o inseto está fazendo.
	enum : uint8_t {
		ANDA = 0, // segue o campo, persegue a presa perto, morde
		BOTE = 1, // o saltador pulando numa presa
		PRESO = 2, // o saltador grudado numa presa, mordendo
		SALTO_MURO = 3, // o saltador pulando um muro
		ATORDOADO = 4, // sacudido para longe: cai e fica tonto
		RECUA = 5, // a horda acabou: volta para a borda e some
		CAVA = 6, // o escavador afundando na terra (doc §76)
		TUNEL = 7, // embaixo da terra, a caminho da saída: não aparece e não leva tiro
		SAI = 8, // saindo da terra, dentro da base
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
		float centro = 0.45f; // a altura do meio do corpo (onde o tiro mira), sobre o chão
		float alcance = 0.5f; // a folga do golpe, além do raio
		int vagas = 3; // quantos atacam a mesma presa ao mesmo tempo; os outros cercam e esperam a vez
		float caca = 1.0f; // o raio de perseguição, vezes o do enxame
		float flanco = 1.0f; // o quanto o ponto de espera abre para os lados (o saltador flanqueia)
		float cerco = 3.0f; // a distância da roda em volta da presa, além dos raios
		bool cava = false; // o escavador: cava um túnel até dentro da base (doc §76)
		bool bomba = false; // a vespa-bomba: mergulha num prédio e estoura (e estoura ao morrer)
		bool matriz = false; // solta crias; o tiro nas costas (o saco) mata as crias de dentro
	};
	struct Onda {
		Vector3 de;
		int campo = 0; // 0: a base; 1 em diante: um campo de caça (doc §73)
		float ang = 0.0f; // de onde vem, visto do alvo (atan2(x, z))
		float t = 0.0f, t_chegou = -1.0f;
		int vivos = 0, esperando = 0;
		bool investe = false, provocada = false;
	};
	// O corpo montado (os números do esqueletos.json). As patas e as foices já vêm dos dois lados.
	struct Perna {
		Vector3 quadril, pe, polo;
		float l1 = 1.0f, l2 = 1.0f;
		int coxa = -1, canela = -1, grupo = 0;
	};
	struct Braco {
		Vector3 ombro, guarda, golpe, erguida, polo;
		float l1 = 0.5f, l2 = 0.8f;
		float lado = 1.0f;
	};
	struct Asa {
		Vector3 base, dir;
		float comp = 1.0f, fase = 0.0f, lado = 1.0f;
	};
	struct Corpo {
		bool ok = false, voa = false;
		float escala = 1.0f, altura = 1.0f, raio = 0.5f;
		float tamanho = 1.0f; // (o TAMANHO do enxame_no.gd, que já vem dentro do `escala`: a carcaça usa só ele)
		float cauda = 0.0f; // o ferrão: quanto o abdome (a cauda) gira para a frente no golpe, em radianos
		// a cauda em juntas (os modelos dele, relatório §263–§264): até três pedaços depois do abdome. Cada um tem a
		// junta e a base do osso no espaço do abdome parado (a peça tem +Z ao longo do osso e o X no eixo da curva da
		// cauda). Balançam de lado no andar (em volta do Y) e se curvam para a frente no golpe (em volta do X)
		Vector3 rabo[3];
		Basis rabo_b[3];
		int n_rabo = 0;
		float rabo_balanco = 0.0f; // o balanço de lado de cada pedaço, em radianos
		Vector3 cabeca, abdomen, mand[2];
		Vector3 boca; // de onde sai o cuspe (o cano do cuspidor, relatório §257), no espaço do corpo
		bool tem_boca = false;
		std::vector<Perna> pernas;
		std::vector<Braco> bracos;
		std::vector<Asa> asas;
	};
	// As peças de cada espécie, um MultiMesh cada (pelo nome da malha no .glb).
	enum : int {
		P_TORAX = 0, P_ABDOMEN, P_CABECA, P_MAND_E, P_MAND_D, P_BRACO, P_FOICE, P_ASA, P_CARCACA,
		P_COXA0, P_CANELA0, P_COXA1, P_CANELA1, P_COXA2, P_CANELA2, P_CAUDA0, P_CAUDA1, P_CAUDA2, P_PECAS
	};
	// Uma peça de uma espécie no desenho: um MultiMesh. `buf` tem o espaço todo (`cap`, o CABE do GDScript); para a
	// placa de vídeo vai só `envio`, do tamanho reservado no MultiMesh (`aloc`, a potência de 2 acima dos que estão
	// em uso; doc §86, a B2). Antes ia o buffer inteiro a cada quadro, cheio de vagas sem ninguém.
	struct Saida {
		RID rid;
		PackedFloat32Array buf;
		PackedFloat32Array envio;
		int n = 0, cap = 0;
		int teto = 0; // até onde `cap` cresce (doc §88): sem isso, o bicho além do CABE mordia sem aparecer
		bool avisou = false; // já avisou no log que bateu no teto
		int aloc = 0; // instâncias reservadas no MultiMesh agora
		int folga = 0; // quadros seguidos com bem menos que o reservado (para encolher sem ficar trocando)
		bool vazio = false; // já mandou o buffer vazio: não precisa mandar de novo
	};
	void reservar(Saida &s, int quantas);
	static constexpr int PERNAS_MAX = 6;
	struct Cuspe {
		Vector3 p, v;
		float t = 0.0f, dur = 0.5f;
	};
	struct Ordem {
		int resta;
		Vector3 centro;
		float raio;
		int esp;
		int onda = -1;
		Vector3 lateral; // a frente: de -largura/2 a +largura/2 nesta direção, e `fundo` para trás
		float largura = 0.0f, fundo = 0.0f;
		float ritmo = 0.0f, acum = 0.0f; // os que saem de um ninho saem aos poucos: tantos por segundo (0: todos)
		int casa = -1; // os guardas de um ninho (doc §37): o índice da casa deles
		float esc = 0.0f, vida_k = 1.0f; // as crias da matriz (doc §76): menores e mais fracas (0: o tamanho de sempre)
	};
	// O túnel de um escavador (doc §76). Os escavadores da mesma onda que cavam perto usam o mesmo, e saem um depois
	// do outro no mesmo ponto, dentro da base.
	struct Tunel {
		Vector3 entrada, saida;
		int id = 0, onda = -1;
		float t = 0.0f; // desde que o primeiro cavou
		float primeira = -1.0f; // quando o primeiro saiu (em `t`)
		float ultima = -1e9f; // quando o último saiu
		float falta = 1e9f; // até o próximo sair (calculado a cada passo; começa "sem conta" para o min)
		int dentro = 0, cavando = 0, sairam = 0;
		bool aberto = true;
	};
	struct Carcaca {
		float x, y, z, head, esc, tom, idade;
		int esp;
		// a queda (doc §112, a H3): enquanto `cai`, o corpo voa e gira a partir de onde o bicho estava; ao pousar,
		// volta à pose da carcaça e se debate um instante. `x` e `z` andam com o voo (o digestor conta por eles).
		float ay = 0.0f, vx = 0.0f, vy = 0.0f, vz = 0.0f, w_head = 0.0f, rol = 0.0f, w_rol = 0.0f, pousou = -1.0f;
		uint8_t morte = 0; // MORTE_TOMBO, MORTE_ARREMESSO ou MORTE_QUEIMA
		bool cai = false;
	};
	enum { MORTE_TOMBO = 0, MORTE_ARREMESSO = 1, MORTE_QUEIMA = 2 };
	struct Presa {
		Vector3 pos;
		float raio = 0.45f;
		bool ar = false;
		bool gruda = true; // o saltador pode grudar nela (o drone da sonda não: doc §150)
	};
	struct Estrutura {
		int i0 = 0, j0 = 0, i1 = -1, j1 = -1;
		float vida = 0.0f, vida_max = 0.0f;
		int tipo = PAREDE;
		bool viva = false;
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
	// a horda e o ataque (doc §28)
	std::vector<float> lado_; // o lugar dele na frente, de -1 a 1: abre o ponto de espera para os lados
	std::vector<uint8_t> modo_; // CHEGA, ESPERA, INVESTE
	std::vector<int16_t> onda_; // -1: sem onda
	std::vector<uint8_t> atac_; // tem a vez de atacar a presa `presa_`
	std::vector<uint8_t> golpes_; // golpes dados nesta vez
	std::vector<float> pend_; // o golpe armado: quando zera, acerta (se a presa ainda estiver ao alcance)
	std::vector<float> recuo_; // depois da vez, recua um pouco antes de voltar à roda
	std::vector<float> bate_; // 1 quando começa um golpe (o desenho consome)
	std::vector<uint8_t> voo_; // o zumbidor: 0 rodeia, 1 mergulha, 2 sobe
	std::vector<int16_t> casa_; // o guarda de um ninho (doc §37): o índice em `casas_`; -1, não é guarda
	std::vector<Vector3> casas_;
	// o estágio 3 (doc §76)
	std::vector<int16_t> tun_; // o túnel do escavador: o índice em `tuneis_`; -1 ainda não cavou; -2 já cavou
	std::vector<int> alvo_e_; // a estrutura que a vespa-bomba escolheu (-1: nenhuma)
	std::vector<int16_t> crias_; // as crias no saco da matriz
	std::vector<uint8_t> elite_; // a elite (doc §78): maior, mais dura, morde mais
	float elite_frac_ = 0.0f;
	static constexpr float ELITE_VIDA = 2.5f, ELITE_MORDIDA = 1.5f, ELITE_ESC = 1.2f;
	inline float forca(int i) const { return elite_[i] ? ELITE_MORDIDA : 1.0f; }
	std::vector<uint8_t> estoura_; // a vespa chegou ao alvo: a thread principal estoura
	// O vigia dos presos (doc §90, a C1): quem quer andar e não sai do lugar. `vig_x_`/`vig_z_` é onde ele estava
	// quando andou pela última vez, `vig_t_` há quanto tempo não sai de perto dali; `segue_`, o tempo seguindo a seta
	// da própria célula; `fuga_`, 1 pedindo para cavar (a thread principal decide) e 2 cavando, embaixo da terra ou
	// saindo.
	std::vector<float> vig_x_, vig_z_, vig_t_, segue_;
	std::vector<uint8_t> fuga_;
	// os avisos de som (doc §116, a I2): a thread de cada inseto marca aqui (`AVISO_CUSPE`, `AVISO_MERGULHO`) e o
	// passo, depois das threads, vira evento; `armado_`: o cuspidor já gorgolejou e cospe na próxima vez
	std::vector<uint8_t> aviso_, armado_;
	int fugas_ = 0;
	void cuidar_fugas(float dt);
	bool saida_fuga(int i, float &sx, float &sz) const;
	bool fila_a_frente(int campo, int c) const;
	int seta(int campo, int c) const; // a célula para onde a seta da célula `c` aponta (-1: nenhuma)
	std::vector<Tunel> tuneis_;
	int tunel_id_ = 0;
	std::vector<float> eventos_; // x, y, z, tipo (o GDScript lê e zera)

	Especie especies_[ESPECIES];

	// chão e campo de fluxo, na mesma grade
	float gx0_ = 0.0f, gz0_ = 0.0f, gp_ = 2.0f;
	int gnx_ = 0, gnz_ = 0;
	std::vector<float> alt_;
	std::vector<uint8_t> bloq_;
	std::vector<float> dist_, fdx_, fdz_;
	std::vector<Vector3> alvos_;
	bool campo_sujo_ = true;
	// Os campos de caça (doc §73): o `k` daqui é o campo k + 1. Refeitos junto com o da base, na mesma tarefa.
	struct Caca {
		std::vector<Vector3> alvos, alvos_b;
		std::vector<float> dist, fdx, fdz, dist_b, fdx_b, fdz_b;
		Vector3 centro;
		float raio = 10.0f;
		bool ativo = false;
		bool na_tarefa = false; // a tarefa ao lado está refazendo este
	};
	std::vector<Caca> cacas_;
	bool cacas_sujas_ = false; // um campo de caça mudou de alvo: refeito na próxima tarefa ao lado (relatório §194)
	int campo_de(int i) const; // o campo que o inseto `i` segue (o da onda dele, se ainda vale)
	int campo_valido(int campo) const;
	void amostrar_em(int campo, float x, float z, float &dx, float &dz) const;
	Vector3 centro_de(int campo) const;
	Vector3 alvo_perto(int campo, float x, float z) const; // o alvo do campo mais perto de (x, z)

	// O campo refeito ao lado (doc §31): o Dijkstra roda numa thread do pool a partir de cópias do chão fechado, das
	// estruturas e dos alvos, enquanto o resto do quadro segue; o resultado entra no primeiro passo em que a tarefa já
	// acabou (até a §194 o passo seguinte esperava por ela). No mapa de 1 km ele custa uns 15 ms, e na thread
	// principal engasgava a cada muro derrubado; na grade de 1,44 km, o dobro.
	std::vector<uint8_t> bloq_b_;
	std::vector<int> estr_b_;
	std::vector<float> mult_b_, dist_b_, fdx_b_, fdz_b_;
	std::vector<Vector3> alvos_b_;
	int64_t campo_tarefa_ = -1;
	float ms_campo_b_ = 0.0f;
	bool campo_ok_ = false; // já existe um campo nesta grade (o primeiro sai na hora)

	float raio_base_ = 10.0f; // até onde vão as estruturas, a partir do módulo
	float espera_dist_ = 30.0f; // o arco de espera fica a isso além do raio da base
	float espera_max_ = 25.0f; // depois que o primeiro chega, a onda espera no máximo isso
	std::vector<Onda> ondas_;
	int onda_atual_ = -1;
	int atac_n_[PRESAS_MAX] = {};

	// estruturas: a célula aponta para a estrutura (-1: nenhuma)
	std::vector<int> estr_;
	std::vector<Estrutura> estruturas_;
	std::vector<int> caidas_;
	std::vector<int> mtick_; // tick em que a célula foi mordida pela última vez
	std::vector<uint16_t> mn_, pn_; // quem morde e quem empurra a célula no tick `mtick_` (o saltador lê para pular)
	float campo_t_ = 0.0f; // tempo desde o último campo
	bool vida_mudou_ = false;

	// hash espacial para vizinhos e consultas
	float hp_ = 3.5f;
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
	std::vector<float> mortes_; // quem morreu desde a última leitura: x, y (o meio do corpo), z, espécie (doc §49)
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

	// desenho: os corpos, as peças e o estado da animação (só na thread principal)
	int cap_carc_ = 0;
	Corpo corpos_[ESPECIES];
	Saida saidas_[ESPECIES][P_PECAS];
	int n_desenho_ = 0;
	int cortes_ = 0; // cópias que não couberam nem no teto da peça (doc §88)
	static int indice_peca(const String &peca); // o índice P_ da peça pelo nome dela no .glb, ou -1
	float tempo_ = 0.0f;
	std::vector<float> pe_, pde_, ppara_; // os pés no mundo, de onde o passo saiu e aonde vai (3 por pé)
	std::vector<float> pt_; // o passo de cada pé: -1 firme no chão, 0..1 no ar
	std::vector<uint8_t> pok_; // os pés já foram postos no chão
	std::vector<float> an_y_, an_pit_, an_rol_, an_erg_, an_olhar_, an_bate_, an_boca_, an_dobra_;
	void escrever_peca(int esp, int peca, const Transform3D &t, float c0, float c1, float c2, float c3);
	void desenhar_corpo(int i, float alfa, float dt);

	// números
	float ms_passo_ = 0.0f, ms_desenho_ = 0.0f, ms_campo_ = 0.0f;
	int mortos_ = 0;
	uint32_t rng_ = 0x9E3779B9u;
	// o jeito da próxima morte (doc §112): quem fere em área diz de onde veio o golpe e com que força; o fogo queima
	int morte_tipo_ = 0;
	Vector3 morte_de_;
	float morte_forca_ = 0.0f, morte_raio_ = 1.0f;
	void nascer_queda(Carcaca &c, int i);
	void cair(Carcaca &c, float dt);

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
	void campo_em(const std::vector<uint8_t> &bloq, const std::vector<int> &estr, const std::vector<float> &mult,
			const std::vector<Vector3> &alvos, std::vector<float> &dist, std::vector<float> &fdx, std::vector<float> &fdz) const;
	void multiplicadores(std::vector<float> &mult) const;
	void campo_ao_lado();
	void lancar_campo();
	void esperar_campo(bool usar);
	void ponto_espera(int i, float &x, float &z) const;
	void mover_chao(int i, float dt, float *dano_presa, float &dano_alvo, int &saltos, std::vector<Cuspe> &pedidos);
	void mover_voo(int i, float dt, float *dano_presa, float &dano_alvo);
	void separar(int i, float x, float z, float raio, float dx, float dz, float &sx, float &sz, float &lado) const;
	void montar_hash();
	int hcelula(float x, float z) const;
	void ferir(int i, float dano);
	void tirar(int i); // some sem carcaça (o recuo)
	void derrubar(int e);
	void morder_estruturas(float dt);
	float couraca(int i, float sx, float sz) const;
	void lancar_cuspe(const Vector3 &de, const Vector3 &ate, std::vector<Cuspe> &saida) const;
	Vector3 saida_cuspe(int i, float x, float y, float z) const;
	void mover_cuspes(float dt);
	int achar_no_segmento(const Vector3 &a, const Vector3 &b, float grossura, float &t_saida) const;
	void compactar();
	void medir_base();
	void cuidar_ondas(float dt);
	// o estágio 3 (doc §76), na thread principal depois do movimento
	void cuidar_tuneis(float dt);
	int abrir_tunel(float x, float z, int onda);
	void mover_bomba(int i, float dt, float &dano_alvo);
	void cuidar_bombas();
	void explodir(int i);
	void cuidar_matrizes();
	void acertou_saco(int i, float f);
	void evento(float x, float y, float z, int tipo);
	template <typename F>
	void na_caixa(float x0, float z0, float x1, float z1, F &&fn) const;
};

} // namespace godot
