class_name Guardado
extends RefCounted
## O que o jogo guarda entre uma partida e outra, num arquivo só (user://relatorio_final.json): os ajustes
## (qualidade, sensibilidade, eixo, vibração, tela cheia) e o progresso. Nos testes e nas fotos (`ativo` falso)
## nada é lido nem gravado, para o resultado não depender da última partida.
## Veio do Fagulha (2026-12-02). O progresso ficou só com o que o robô usa (peças, armas e corpo); o da ilha
## (lugares, memórias, amigos, rotas...) saiu. A pasta do save vem do nome do jogo, então não se mistura com a
## do Fagulha.

const ARQUIVO := "user://relatorio_final.json"
const PADRAO := {
	"ajustes": {"qualidade": 1, "sensibilidade": 2, "inverter_y": false, "vibra": true, "atualizar": true, "tela_cheia": true},
	"progresso": {"pecas": [], "melhorias": [], "energia_base": 100.0, "escaneados": [], "arsenal": {}, "corpo": {}, "corpo_vistos": {}},
}

static var ativo := true
static var dados := {}
static var gravacoes := 0
static var sem_progresso := false  # nada do progresso é gravado (no Fagulha, a simulação do tutorial)
static var apagado := false  # o progresso foi apagado nesta partida: nada mais dele é gravado até reabrir o jogo


static func carregar() -> void:
	dados = PADRAO.duplicate(true)
	if not ativo or not FileAccess.file_exists(ARQUIVO):
		return
	var lido = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))
	if not (lido is Dictionary):
		return
	for parte: String in PADRAO:
		if lido.get(parte) is Dictionary:
			for chave: String in (lido[parte] as Dictionary):
				(dados[parte] as Dictionary)[chave] = lido[parte][chave]


static func salvar() -> void:
	if not ativo:
		return
	var f := FileAccess.open(ARQUIVO, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(dados, "\t"))
		gravacoes += 1


static func ajuste(nome: String):
	if dados.is_empty():
		carregar()
	return (dados["ajustes"] as Dictionary).get(nome, (PADRAO["ajustes"] as Dictionary)[nome])


static func por_ajuste(nome: String, valor) -> void:
	if dados.is_empty():
		carregar()
	(dados["ajustes"] as Dictionary)[nome] = valor
	salvar()


static func progresso(nome: String):
	if dados.is_empty():
		carregar()
	return (dados["progresso"] as Dictionary).get(nome, (PADRAO["progresso"] as Dictionary)[nome])


static func por_progresso(nome: String, valor, gravar := true) -> void:
	if dados.is_empty():
		carregar()
	if apagado or sem_progresso:
		return
	(dados["progresso"] as Dictionary)[nome] = valor
	if gravar:
		salvar()


## Apaga o progresso (os ajustes ficam).
static func recomecar_progresso() -> void:
	if dados.is_empty():
		carregar()
	dados["progresso"] = (PADRAO["progresso"] as Dictionary).duplicate(true)
	# o que está na memória do jogo (peças, armas, lugares, memórias) seria regravado em seguida: a partir
	# daqui o progresso desta partida não vai mais para o arquivo
	apagado = true
	salvar()
