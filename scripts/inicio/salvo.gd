class_name Salvo
extends RefCounted
## O save em disco (doc §30.1, §89): um só, gravado pelo jogo no começo de cada calma, de tempos em tempos na calma e
## ao sair nela. Guarda o planeta (`Mundo.retrato`) e o retrato da partida (base, partida, montagem, arsenal).
## O save de antes fica ao lado (".anterior"): se o arquivo não abre, a leitura volta a ele. As baterias e as fotos
## nunca gravam.

## 2: o mapa de 1 km (doc §31); 3: o de 2 km, com ninhos (doc §37); 4: o jogo da sonda (relatório §162). Os antigos
## não abrem. O save da sonda ainda não existe: por ora ninguém grava, e o Continuar do menu fica apagado.
const VERSAO := 4

## Onde fica o save (a bateria da abertura troca por um de teste).
static var arquivo := "user://relatorio.save"

## O menu liga antes de abrir o jogo: o jogo monta o planeta do save e volta à calma guardada.
static var continuar := false
## Desligado nas baterias e nas fotos (e com `--sem-save`).
static var ligado := true
## Quando o save em disco foi gravado (o "quando" dele, hora local; vazio se não há): a pausa mostra há quanto tempo.
static var quando := ""
static var _avisou := false


static func existe() -> bool:
	return not ler().is_empty()


## O save inteiro, ou {} se não há (ou é de outra versão, ou está estragado e a cópia anterior também).
static func ler() -> Dictionary:
	var d := _ler_de(arquivo)
	if d.is_empty():
		d = _ler_de(arquivo + ".anterior")
		if not d.is_empty() and not _avisou:
			_avisou = true
			push_warning("Salvo: %s não abriu; vale a cópia anterior, de %s" % [arquivo, d.get("quando", "?")])
	quando = String(d.get("quando", ""))
	return d


static func _ler_de(caminho: String) -> Dictionary:
	if not FileAccess.file_exists(caminho):
		return {}
	var f := FileAccess.open(caminho, FileAccess.READ)
	if f == null:
		return {}
	var d: Variant = f.get_var()
	if not d is Dictionary or int(d.get("versao", 0)) != VERSAO or not d.get("mundo") is Dictionary or not d.get("retrato") is Dictionary:
		return {}
	return d


## Há quantos segundos o save foi gravado (-1 se não há). Conta na hora local, a mesma do "quando".
static func idade() -> float:
	if quando == "":
		return -1.0
	var agora := Time.get_unix_time_from_datetime_string(Time.get_datetime_string_from_system(false, true))
	return maxf(0.0, float(agora - Time.get_unix_time_from_datetime_string(quando)))


## Grava; false se o save está desligado ou não deu.
static func gravar(mundo: Mundo, retrato: Dictionary, ciclo: int, estagio: int, tempo_jogo: float) -> bool:
	if not ligado:
		return false
	var agora := Time.get_datetime_string_from_system(false, true)
	var d := {"versao": VERSAO, "mundo": mundo.retrato(), "nome": mundo.nome, "bioma": mundo.bioma, "retrato": retrato,
		"ciclo": ciclo, "estagio": estagio, "tempo": tempo_jogo, "quando": agora}
	# grava ao lado, confere lendo de volta e só então troca: um jogo fechado (ou um disco cheio) no meio da gravação
	# não estraga o save. O de antes vira a cópia anterior.
	var tmp := arquivo + ".novo"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("Salvo: não deu para gravar %s (%d)" % [tmp, FileAccess.get_open_error()])
		return false
	f.store_var(d)
	f.close()
	if _ler_de(tmp).is_empty():
		push_error("Salvo: %s saiu estragado; fica o save de antes" % tmp)
		return false
	var real := ProjectSettings.globalize_path(arquivo)
	if FileAccess.file_exists(arquivo):
		DirAccess.rename_absolute(real, real + ".anterior")
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), real) != OK:
		push_error("Salvo: não deu para trocar %s" % arquivo)
		return false
	quando = agora
	return true


## Apaga o save, a cópia anterior e a gravação pela metade.
static func apagar() -> void:
	for a in [arquivo, arquivo + ".anterior", arquivo + ".novo"]:
		if FileAccess.file_exists(a):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(a))
	quando = ""
