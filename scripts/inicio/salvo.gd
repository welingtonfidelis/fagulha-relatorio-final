class_name Salvo
extends RefCounted
## O save em disco (doc §30.1): um só, gravado pelo jogo no começo de cada calma, o mesmo ponto da volta da
## derrota (§16). Guarda o planeta (`Mundo.retrato`) e o retrato da partida (base, partida, montagem, arsenal).
## As baterias e as fotos nunca gravam.

const VERSAO := 3  # 2: o mapa de 1 km (doc §31); 3: o de 2 km, com ninhos (doc §37). Os antigos não abrem

## Onde fica o save (a bateria da abertura troca por um de teste).
static var arquivo := "user://relatorio.save"

## O menu liga antes de abrir o jogo: o jogo monta o planeta do save e volta à calma guardada.
static var continuar := false
## Desligado nas baterias e nas fotos (e com `--sem-save`).
static var ligado := true


static func existe() -> bool:
	return FileAccess.file_exists(arquivo) and not ler().is_empty()


## O save inteiro, ou {} se não há (ou é de outra versão, ou está estragado).
static func ler() -> Dictionary:
	if not FileAccess.file_exists(arquivo):
		return {}
	var f := FileAccess.open(arquivo, FileAccess.READ)
	if f == null:
		return {}
	var d: Variant = f.get_var()
	if not d is Dictionary or int(d.get("versao", 0)) != VERSAO or not d.has("mundo") or not d.has("retrato"):
		return {}
	return d


static func gravar(mundo: Mundo, retrato: Dictionary, ciclo: int, estagio: int, tempo_jogo: float) -> void:
	if not ligado:
		return
	var d := {"versao": VERSAO, "mundo": mundo.retrato(), "nome": mundo.nome, "bioma": mundo.bioma, "retrato": retrato,
		"ciclo": ciclo, "estagio": estagio, "tempo": tempo_jogo, "quando": Time.get_datetime_string_from_system(false, true)}
	# grava ao lado e troca: um jogo fechado no meio da gravação não estraga o save anterior
	var tmp := arquivo + ".novo"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("Salvo: não deu para gravar %s (%d)" % [tmp, FileAccess.get_open_error()])
		return
	f.store_var(d)
	f.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(arquivo))


static func apagar() -> void:
	if FileAccess.file_exists(arquivo):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(arquivo))
