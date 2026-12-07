class_name Botoes
extends RefCounted
## As imagens dos botões (Input Prompts do Kenney, CC0, em assets/ui/botoes/) e o texto que as mistura com
## palavras. Num texto, `{acao}` vira a imagem do botão daquela ação no aparelho que o jogador está usando
## (controle ou teclado e mouse), e `{@nome}` vira uma imagem certa, pelo nome do arquivo (`{@l3}`, `{@k_w}`).
## Quem desenha chama `desenhar` de dentro do `_draw`; para pôr numa tela de nós, há o `TextoBotoes`.

const PASTA := "res://assets/ui/botoes/"
# ação -> [imagens no controle, imagens no teclado e mouse]
const ACOES := {
	"mover": [["al"], ["k_w", "k_a", "k_s", "k_d"]],
	"olhar": [["ar"], ["m"]],
	"pular": [["x"], ["k_espaco"]],
	"correr": [["al"], ["k_shift"]],  # no controle, o analógico até o fim (o L3 ficou sem ação)
	"voar": [["x"], ["k_shift"]],
	"pairar": [["l2"], ["k_f"]],
	"golpe": [["tri"], ["k_v"]],
	"sentar": [[], ["k_ctrl"]],
	"espada": [["quad"], ["k_x"]],
	"soltar": [["o"], ["k_c"]],
	"mirar": [["l2"], ["m_dir"]],
	"atirar": [["r2"], ["m_esq"]],
	"marcar": [["baixo"], ["k_q"]],
	"roda": [["l1"], ["k_r"]],
	"granada": [["r1"], ["k_g"]],
	"luz": [[], ["k_l"]],
	"ordem_seguir": [["cima"], ["k_z"]],
	"ordem_segurar": [["esq"], ["k_b"]],
	"agir": [["tri"], ["k_e"]],
	"sonda_apoio": [["cima"], ["k_z"]],
	"sonda_pulso": [["esq"], ["k_b"]],
	"sonda_mina": [["baixo"], ["k_q"]],
	"sonda_aranha": [["dir"], ["k_t"]],
	"menu": [["options"], ["k_esc"]],
	"caderno": [["create"], ["k_m"]],
	"drone": [["create"], ["k_m"]],
	"medidor": [["l1", "r1"], ["k_f3"]],
}

# o nome de cada imagem, para as linhas que não desenham imagens (`texto`); as teclas de uma letra são a própria letra
const NOMES := {
	"al": "analógico esquerdo", "ar": "analógico direito", "x": "✕", "o": "○", "tri": "△", "quad": "□",
	"l1": "L1", "r1": "R1", "l2": "L2", "r2": "R2", "l3": "L3", "r3": "R3", "cima": "↑", "baixo": "↓", "esq": "←",
	"dir": "→", "options": "Options", "create": "Create", "touchpad": "touchpad", "m": "mouse", "m_dir": "botão direito",
	"m_esq": "clique", "m_meio": "botão do meio", "k_espaco": "Espaço", "k_shift": "Shift", "k_ctrl": "Ctrl",
	"k_esc": "Esc", "k_tab": "Tab", "k_f3": "F3",
}

static var controle := false  # o último aparelho usado foi o controle
static var trocas := 0  # quantas vezes o aparelho mudou (quem desenha confere para redesenhar)
static var _tex := {}
static var _re: RegEx
static var _olhou := false


## Chamado com cada evento de entrada: guarda qual aparelho o jogador está usando.
static func observar(ev: InputEvent) -> void:
	var novo := controle
	if ev is InputEventJoypadButton:
		novo = true
	elif ev is InputEventJoypadMotion:
		if absf((ev as InputEventJoypadMotion).axis_value) < 0.5:
			return
		novo = true
	elif ev is InputEventKey or ev is InputEventMouseButton:
		novo = false
	elif ev is InputEventMouseMotion:
		if (ev as InputEventMouseMotion).relative.length() < 6.0:
			return
		novo = false
	else:
		return
	if novo != controle or not _olhou:
		_olhou = true
		controle = novo
		trocas += 1


## Antes do primeiro toque: havendo controle ligado, as imagens são as dele.
static func comecar() -> void:
	if not _olhou:
		controle = not Input.get_connected_joypads().is_empty()


## O texto com `{acao}` trocado pelo nome do botão no aparelho em uso, sem imagem (doc §99, a F4): para as linhas
## que não desenham imagens (a roda de armas, as cartas, os avisos). "{atirar} atira" vira "R2 atira" no controle e
## "clique atira" no teclado. As teclas de uma letra se juntam ("WASD"); as outras, com "+".
static func texto(t: String, forcar := -1) -> String:
	if not t.contains("{"):
		return t
	var no_controle := controle if forcar < 0 else forcar == 1
	if _re == null:
		_re = RegEx.create_from_string("\\{(@?)([a-z_0-9]+)\\}")
	var saida := ""
	var de := 0
	for m in _re.search_all(t):
		saida += t.substr(de, m.get_start() - de)
		de = m.get_end()
		var imgs: Array = [m.get_string(2)] if m.get_string(1) == "@" else (ACOES[m.get_string(2)][0 if no_controle else 1] if ACOES.has(m.get_string(2)) else [])
		var nomes: Array[String] = []
		var curtos := true
		for img: String in imgs:
			var n: String = NOMES.get(img, img.substr(2).to_upper() if img.begins_with("k_") else img)
			nomes.append(n)
			curtos = curtos and n.length() == 1
		saida += ("" if curtos else "+").join(nomes) if not nomes.is_empty() else m.get_string()
	return saida + t.substr(de)


## Um texto ou outro, pelo aparelho em uso (doc §99): para os rodapés dos menus, que não têm ação com imagem.
static func um(no_controle: String, no_teclado: String) -> String:
	return no_controle if controle else no_teclado


static func textura(nome: String) -> Texture2D:
	if not _tex.has(nome):
		var caminho := PASTA + nome + ".png"
		_tex[nome] = load(caminho) if ResourceLoader.exists(caminho) else null
	return _tex[nome]


## Quebra o texto em pedaços: String para as palavras, Texture2D para as imagens.
static func pedacos(texto: String, forcar := -1) -> Array:
	var no_controle := controle if forcar < 0 else forcar == 1
	var saida: Array = []
	var resto := texto
	while true:
		var a := resto.find("{")
		var b := resto.find("}", a)
		if a < 0 or b < 0:
			break
		if a > 0:
			saida.append(resto.substr(0, a))
		var chave := resto.substr(a + 1, b - a - 1)
		var nomes: Array = []
		if chave.begins_with("@"):
			nomes = [chave.substr(1)]
		elif ACOES.has(chave):
			nomes = ACOES[chave][0 if no_controle else 1]
		for n: String in nomes:
			var t := textura(n)
			if t:
				saida.append(t)
			else:
				saida.append(n)
		resto = resto.substr(b + 1)
	if resto != "":
		saida.append(resto)
	return saida


static func _lado(tamanho: int) -> float:
	return tamanho * 1.7


static func largura(texto: String, fonte: Font, tamanho: int, forcar := -1) -> float:
	var w := 0.0
	for p in pedacos(texto, forcar):
		if p is Texture2D:
			w += _lado(tamanho) + 2.0
		else:
			w += fonte.get_string_size(String(p), HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x
	return w


## Desenha o texto com as imagens a partir de `pos` (a linha de base do texto, como no `draw_string`). Com
## `contorno` > 0, o texto ganha a borda escura da tela do jogo (legível sobre o chão claro).
static func desenhar(tela: CanvasItem, fonte: Font, pos: Vector2, texto: String, tamanho: int, cor: Color, forcar := -1, contorno := 0) -> void:
	var x := pos.x
	var lado := _lado(tamanho)
	for p in pedacos(texto, forcar):
		if p is Texture2D:
			tela.draw_texture_rect(p, Rect2(x, pos.y - tamanho * 0.36 - lado * 0.5, lado, lado), false, Color(1, 1, 1, cor.a))
			x += lado + 2.0
		else:
			if contorno > 0:
				tela.draw_string_outline(fonte, Vector2(x, pos.y), String(p), HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, contorno, Color(0, 0, 0, 0.65 * cor.a))
			tela.draw_string(fonte, Vector2(x, pos.y), String(p), HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, cor)
			x += fonte.get_string_size(String(p), HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x
