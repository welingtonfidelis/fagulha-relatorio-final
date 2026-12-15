class_name Letras
extends RefCounted
## A letra do jogo (relatório §324, VISUAL-HUD §5): todas as telas desenham com `ThemeDB.fallback_font`, e aqui ela
## vira a letra livre escolhida (as três baixadas do Google Fonts, com a licença OFL em cada pasta de
## `assets/ui/letras/`). O que a letra não tiver (setas, símbolos) cai na da Godot. `--letra=<nome>` troca para as
## fotos; "padrao" é a da Godot.

const LETRAS := {
	"exo2": ["res://assets/ui/letras/exo2/Exo2-SemiBold.ttf"],
	"barlow": ["res://assets/ui/letras/barlow/BarlowSemiCondensed-SemiBold.ttf"],
	"rajdhani": ["res://assets/ui/letras/rajdhani/Rajdhani-SemiBold.ttf"],
}
const ESCOLHIDA := "exo2"  # (a escolha dele, 2026-12-14: "familia de letras A"; relatório §324.1)


static func aplicar() -> void:
	var nome := ESCOLHIDA
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--letra="):
			nome = a.trim_prefix("--letra=")
	if not LETRAS.has(nome):
		return
	# (o seminegrito, o peso da letra da Godot; as letras variáveis perdiam o peso quando o `Estilo` as embrulhava)
	var arq := (load(String(LETRAS[nome][0])) as FontFile).duplicate() as FontFile
	arq.fallbacks = [ThemeDB.fallback_font]
	ThemeDB.fallback_font = arq
	# (os rótulos sem o `Estilo`, como a legenda do prólogo, tiram a letra do tema padrão, montado antes daqui)
	ThemeDB.get_default_theme().default_font = arq
