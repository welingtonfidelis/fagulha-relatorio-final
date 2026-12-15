class_name Icones
## Os ícones da tela (docs/VISUAL-HUD.md §7): os desenhos de traço dos rascunhos 2D (tools/rascunhos_hud.py e
## rascunhos_hud2.py), em SVG de 24 × 24, rasterizados na hora no tamanho em que aparecem e guardados. Saem brancos:
## a cor vem na hora de desenhar. Na tela com outra escala (a janela maior que 1600 × 900), `escala` sobe e o ícone é
## rasterizado maior, para não borrar. As seis perguntas da colônia (`agua`, `ar`, `solo`, `energia`, `abrigo`, `perigo`) e
## os tipos de lugar dos biomas (`vidro`, `colosso`...) são da L7 (relatório §215).

const D := {
	"abrigo": "<path d='M2.5 20.5h19'/><path d='M4.5 20.5V12a7.5 7.5 0 0 1 15 0v8.5'/><path d='M9 20.5v-4.5a3 3 0 0 1 6 0v4.5'/>",
	"agua": "<path d='M12 3c3.5 4.6 6 8 6 11a6 6 0 0 1-12 0c0-3 2.5-6.4 6-11z'/><path d='M9 15a3 3 0 0 0 3 3'/>",
	"ambar": "<path d='M12 2.5c4.5 5 7 8.4 7 11.5a7 7 0 0 1-14 0c0-3.1 2.5-6.5 7-11.5z'/><ellipse cx='12' cy='15' rx='1.6' ry='2.6'/><path d='M10.4 14l-2-1.2M13.6 14l2-1.2M10.4 16.2l-2 1.2M13.6 16.2l2 1.2'/>",
	"apoio": "<rect x='8' y='10' width='8' height='5' rx='1.6'/><path d='M8 12.5H4.5M16 12.5h3.5M2 9.5h5M17 9.5h5M4.5 9.5v3M19.5 9.5v3M12 15v3.5'/>",
	"arca": "<path d='M2.5 12h16'/><path d='M18.5 8.5c2 .6 3 2 3 3.5s-1 2.9-3 3.5c.4-2.3.4-4.7 0-7z'/><rect x='5' y='9.5' width='3' height='5' rx='.6'/><rect x='9.5' y='9.5' width='3' height='5' rx='.6'/><rect x='14' y='9.5' width='3' height='5' rx='.6'/><path d='M6 9.5l-1.5-5M11 9.5l-1.5-5M6 14.5l-1.5 5M11 14.5l-1.5 5M2.5 12l-1-1.5M2.5 12l-1 1.5'/>",
	"ar": "<path d='M3 8h10a3 3 0 1 0-3-3'/><path d='M3 12.5h15a3 3 0 1 1-3 3'/><path d='M3 17h6'/>",
	"aranha": "<circle cx='12' cy='12' r='3.4'/><path d='M12 8.6V5.5M9.2 10.2L4.5 6.2 3.3 9M14.8 10.2l4.7-4 1.2 2.8M8.6 12.2H3.2L2 15M15.4 12.2h5.4L22 15M9.4 14.3l-4 4v2.7M14.6 14.3l4 4v2.7'/>",
	"base": "<path d='M3 20.5V10l9-6.3 9 6.3v10.5z'/><path d='M9 20.5v-6h6v6'/>",
	"bateria": "<rect x='5.5' y='5' width='13' height='16.5' rx='1.6'/><path d='M9 2.5h6M12.8 8.5l-2.6 4.6h3.6l-2.6 4.6'/>",
	"blindagem": "<path d='M12 2.8l8 3v6.2c0 5-3.6 8.2-8 9.4-4.4-1.2-8-4.4-8-9.4V5.8z'/><path d='M8 10.5h8M8 14.5h8'/>",
	"cadeado": "<rect x='5' y='10.5' width='14' height='10' rx='1.5'/><path d='M8 10.5V7.5a4 4 0 0 1 8 0v3'/>",
	"caixa": "<path d='M3.5 8l8.5-4.5L20.5 8v9L12 21.5 3.5 17z'/><path d='M3.5 8L12 12.5 20.5 8M12 12.5v9'/>",
	"caminho": "<path d='M3 12h13M12 7l5 5-5 5'/><path d='M20 5v14' stroke-dasharray='2 2'/>",
	"canhao": "<rect x='2' y='9' width='7' height='8' rx='1.2'/><path d='M9 10.5l12-2.5v7l-12-1'/><path d='M4 17v3h4'/>",
	"carapaca": "<path d='M3 17a9 9 0 0 1 18 0z'/><path d='M8 17c0-5 1.8-9 4-9s4 4 4 9M12 8v9'/><path d='M3 17l-.5 3.5h19L21 17'/>",
	"cascata": "<path d='M2.5 4h19'/><path d='M5 4l1.5 12L8 4M10 4l2 17 2-17M16 4l1.5 10L19 4'/>",
	"casco": "<path d='M12 2.5l8.5 4.8v9.4L12 21.5l-8.5-4.8V7.3z'/><path d='M12 7.5v9M7.6 10l8.8 4.5'/>",
	"check": "<path d='M5 12.5l4.5 4.5L19 7'/>",
	"cheiro": "<path d='M6 21c-2.4-3 2.4-5 0-8.5s2.4-5.5 0-9M12 21c-2.4-3 2.4-5 0-8.5s2.4-5.5 0-9M18 21c-2.4-3 2.4-5 0-8.5s2.4-5.5 0-9'/>",
	"cofre": "<path d='M3 21h18'/><path d='M7 21c-1.6-5.6-.6-11.4 5-18.5 5.6 7.1 6.6 12.9 5 18.5'/><path d='M12 2.5c-2.6 5.5-2.8 12.2-1.4 18.5M12 2.5c2.6 5.5 2.8 12.2 1.4 18.5'/>",
	"colmeia": "<path d='M8 21.5h8L15 17H9zM9 17l-.6-4.5h7.2L15 17M8.4 12.5L9 8h6l.6 4.5M9 8l1.2-4.5h3.6L15 8'/><path d='M12 14.6v.1M12 10.2v.1M12 5.8v.1'/>",
	"colosso": "<path d='M2.5 21h19'/><path d='M4 21C4 12 7.5 5.5 12 5.5S20 12 20 21'/><path d='M8 21c0-6 1.8-10.5 4-10.5s4 4.5 4 10.5M12 5.5V21'/>",
	"conserto": "<path d='M15 2.8a5 5 0 0 0-4.4 7.1l-7.4 7.4 3.5 3.5 7.4-7.4a5 5 0 0 0 7.1-4.4l-3 1.3-2.3-2.3z'/>",
	"corpo_perdido": "<rect x='7' y='4.5' width='10' height='7' rx='1'/><path d='M9 11.5L4 20.5M15 11.5l5 9M12 11.5v9M3 3l18 18'/>",
	"corrida": "<path d='M3 6l6 6-6 6M10 6l6 6-6 6M17 6l4 6-4 6'/>",
	"cristal": "<path d='M12 2.5l4 6-4 13-4-13z'/><path d='M8 8.5h8M5 21.5l2.5-8M19 21.5l-2.5-8'/>",
	"desconhecido": "<ellipse cx='12' cy='14.5' rx='3.6' ry='5.6' stroke-dasharray='2 2'/><circle cx='12' cy='6.4' r='2.4' stroke-dasharray='2 2'/><path d='M10.6 13a1.5 1.5 0 1 1 2.2 1.3c-.6.4-.8.8-.8 1.4M12 18.2v.2'/>",
	"drone": "<rect x='6' y='8' width='12' height='7.5' rx='2.4'/><circle cx='12' cy='11.8' r='2'/><path d='M6 11H2.5M18 11h3.5M1 7.5h5M18 7.5h5M9 15.5l-1 3M15 15.5l1 3'/>",
	"drone_forte": "<rect x='5' y='9' width='10' height='6' rx='1.8'/><path d='M5 12H2M15 12h3M1 8h4M15 8h4M10 15v3'/><path d='M20 15v6M17 18h6'/>",
	"energia": "<path d='M13.5 2.5L5 13.5h6l-1.5 8 8.5-11h-6z'/>",
	"escaner_rapido": "<rect x='8' y='2.5' width='8' height='5' rx='1.5'/><path d='M12 7.5L4.5 20.5h15z' stroke-dasharray='2.2 1.8'/><path d='M9 15.5h6'/>",
	"faisca": "<path d='M12 2.5l2.2 6.8 7.3.2-5.9 4.3 2.2 7-5.8-4.3-5.8 4.3 2.2-7-5.9-4.3 7.3-.2z'/>",
	"flor": "<path d='M12 21.5V15'/><path d='M3.5 6.5C5 11.5 8 15 12 15s7-3.5 8.5-8.5'/><path d='M5 4.5c2-1 4.6-1.5 7-1.5s5 .5 7 1.5'/><path d='M6 8.5L4 9.5M8.5 11.5l-1.5 1.5M18 8.5l2 1M15.5 11.5l1.5 1.5M7 4l-.5-2M12 3V1M17 4l.5-2'/>",
	"foguetes": "<path d='M3 6.5h12l5 2.5-5 2.5H3z'/><path d='M3 13.5h12l5 2.5-5 2.5H3z'/><path d='M6 6.5v5M6 13.5v5'/>",
	"inseto": "<ellipse cx='12' cy='14.5' rx='3.6' ry='5.6'/><circle cx='12' cy='6.4' r='2.4'/><path d='M8.6 11.5L3.5 8.5M8.4 15l-5 1M8.8 18.2l-4 3M15.4 11.5l5.1-3M15.6 15l5 1M15.2 18.2l4 3'/>",
	"lanca_chamas": "<rect x='2' y='11' width='9' height='4.5' rx='1'/><path d='M11 13.2h2.5'/><path d='M13.5 13.2c3-3.6 5-2.6 7-6-.8 3 1.4 4.3.3 7.2-1 3-4.3 4-7.3 1.9'/>",
	"lua": "<path d='M19.5 14.5A8 8 0 0 1 9.5 4.5a8 8 0 1 0 10 10z'/>",
	"lugar": "<path d='M12 2.5l7 9.5-7 9.5-7-9.5z'/><circle cx='12' cy='12' r='2'/>",
	"mapa": "<path d='M3 6.2l6-2.6 6 2.6 6-2.6v14.6l-6 2.6-6-2.6-6 2.6z'/><path d='M9 3.6v14.6M15 6.2v14.6'/>",
	"marca": "<path d='M6.5 21.5v-19'/><path d='M6.5 3.5h11l-3 4 3 4h-11'/>",
	"metralhadora": "<rect x='2.5' y='8.5' width='8' height='7' rx='1'/><path d='M10.5 10h10M10.5 12h10M10.5 14h10M5 15.5v3'/>",
	"metralhadora2": "<rect x='2' y='4' width='7' height='6' rx='1'/><path d='M9 6h12M9 8h12'/><rect x='2' y='14' width='7' height='6' rx='1'/><path d='M9 16h12M9 18h12'/>",
	"minas": "<path d='M4.5 17.5a7.5 7.5 0 0 1 15 0z'/><path d='M12 6v3.5M6.2 8.2l2 2.6M17.8 8.2l-2 2.6M2.5 17.5h19'/>",
	"monolitos": "<path d='M2.5 21.5h19'/><path d='M4 21.5V9l2.4-2 2.2 2v12.5M10 21.5V5l2-2.5L14 5v16.5M15.8 21.5V11l2.1-1.6 2.1 1.6v10.5'/>",
	"morteiro": "<path d='M3 21h9'/><path d='M5.5 21l4-8.5 3 1.5-2.5 7'/><path d='M12 9.5c2.2-5.5 7-5.5 9 .5' stroke-dasharray='2 2.2'/><circle cx='21' cy='12' r='1.1'/>",
	"nave": "<path d='M2.5 20h19'/><path d='M6.5 20l3-10a4 4 0 0 1 7.6 2.4L15 20'/><path d='M8 15l8.2 2'/><path d='M14.5 6.4L17 2.5M18 10l3.5-1'/>",
	"ninho": "<path d='M2.5 13c0 5 4.2 8 9.5 8s9.5-3 9.5-8z'/><path d='M4 16h16'/><circle cx='8.8' cy='10.2' r='2.3'/><circle cx='15' cy='10.2' r='2.3'/><circle cx='12' cy='6.4' r='2.1'/>",
	"olho": "<path d='M2 12s3.8-6.5 10-6.5S22 12 22 12s-3.8 6.5-10 6.5S2 12 2 12z'/><circle cx='12' cy='12' r='2.8'/>",
	"onda": "<path d='M2 17c3-6 5-6 8 0s5 6 8 0 3-4 4-2'/><path d='M2 10c3-6 5-6 8 0s5 6 8 0'/>",
	"ossada": "<path d='M4 20c2-8 6-12 16-14'/><path d='M7 14.5l-3-2M9.5 11l-2.5-3M13 8.6l-1.6-3.3M16.6 7.2l-.6-3.4'/>",
	"ovo": "<path d='M12 2.5c3.6 0 6.5 5.4 6.5 10a6.5 6.5 0 0 1-13 0c0-4.6 2.9-10 6.5-10z'/><path d='M10 6c1 2.5-.5 4.5.5 7.5M14.5 7c-.8 2 .6 4-.3 6.5'/><path d='M2 20h3.5M18.5 20H22'/>",
	"pancada": "<path d='M13.5 2 5 13.5h5.6L9.5 22 19 9.8h-5.8z'/>",  # a descarga (□, relatório §225): um raio
	"parar": "<rect x='6' y='5' width='4' height='14' rx='1'/><rect x='14' y='5' width='4' height='14' rx='1'/>",
	"pedra": "<path d='M4 20.5l2-9 6-7 6 4 2 12z'/><path d='M9 12l3-2 3 3M10 16h5'/>",
	"perigo": "<path d='M12 3l9.5 17h-19z'/><path d='M12 9.5v5M12 17.4v.1'/>",
	"pincel": "<path d='M14.5 4.5l5 5-8 8-5-5z'/><path d='M6.5 12.5c-2 .3-3 1.8-3 3.6 0 1.4-.6 2.3-1.5 2.9 3 .7 6.3-.2 7.5-3.5'/><path d='M16.5 2.5l5 5'/>",
	"pernas": "<path d='M7 3l3.5 7.5-3 6.5 2 4M10.5 10.5l6 3.2 1.8 7'/><path d='M15.5 4h5.5M17 7.5h4'/>",
	"pontos_fracos": "<circle cx='12' cy='12' r='7'/><path d='M12 2v6M12 16v6M2 12h6M16 12h6'/><circle cx='12' cy='12' r='1'/>",
	"preso": "<rect x='3.5' y='3.5' width='17' height='17' rx='1.5'/><ellipse cx='12' cy='13' rx='2.4' ry='3.8'/><path d='M9.6 11.2l-2.6-1.6M14.4 11.2l2.6-1.6M9.6 14.6L7 16.2M14.4 14.6l2.6 1.6M12 9.2V7.2'/>",
	"pulso": "<circle cx='12' cy='12' r='2.2'/><circle cx='12' cy='12' r='6'/><circle cx='12' cy='12' r='9.8' stroke-dasharray='3 2.4'/>",
	"relogio": "<circle cx='12' cy='12' r='9'/><path d='M12 7v5l3.5 2.5'/>",
	"resina": "<path d='M3 17c2-3 5-4 9-4s7 1 9 4c-2 3-5 4-9 4s-7-1-9-4z'/><path d='M12 4c2 3 3 4.5 3 6a3 3 0 0 1-6 0c0-1.5 1-3 3-6z'/>",
	"seta": "<path d='M5 12h14M13 6l6 6-6 6'/>",
	"sob_gelo": "<ellipse cx='12' cy='13' rx='9.5' ry='6.5'/><path d='M6.5 14c1.6-2.2 4-3.3 6.8-2.6 2 .5 3.2 1.6 3.7 2.6-2 .7-4 1-6 .8-1.8-.2-3.3-.4-4.5-.8z'/><path d='M14.5 6.8l-2 3.4 1.5 2.2'/>",
	"sol": "<circle cx='12' cy='12' r='4'/><path d='M12 2.5v2.5M12 19v2.5M2.5 12H5M19 12h2.5M5.3 5.3l1.8 1.8M16.9 16.9l1.8 1.8M5.3 18.7l1.8-1.8M16.9 7.1l1.8-1.8'/>",
	"solda": "<path d='M3.5 20.5l8-8'/><path d='M11.5 12.5l3-3 3 3-3 3z'/><path d='M18.5 5.5l2-2M19.5 9h3M15 4.5V1.5'/>",
	"solo": "<path d='M2.5 14h19M4.5 18h15M7 22h10'/><path d='M12 14V7.5'/><path d='M12 10c-1-2.6-3.6-3.6-6-3.2.3 2.4 2.9 3.7 6 3.2zM12 8.5c1-2.6 3.6-3.6 6-3.2-.3 2.4-2.9 3.7-6 3.2z'/>",
	"sonda": "<rect x='7' y='4.5' width='10' height='7' rx='1'/><path d='M9 11.5L4 20.5M15 11.5l5 9M12 11.5v9M10 2v2.5'/>",
	"torre": "<rect x='5' y='9' width='14' height='7' rx='1.5'/><path d='M8 9V6.5h8V9M19 12h3M12 16v4M8 20h8'/>",
	"terra": "<circle cx='12' cy='12' r='9'/><path d='M3 12h18M12 3c3 3 3 15 0 18M12 3c-3 3-3 15 0 18'/>",
	"tripe": "<circle cx='12' cy='5' r='2.2'/><path d='M12 7.2V11M12 11L5 21.5M12 11l7 10.5M12 11v10.5'/>",
	"vigia": "<circle cx='12' cy='14' r='2'/><path d='M8.2 10.2a5.4 5.4 0 0 0 0 7.6M15.8 10.2a5.4 5.4 0 0 1 0 7.6M5.4 7.4a9.4 9.4 0 0 0 0 13.2M18.6 7.4a9.4 9.4 0 0 1 0 13.2M12 12V3'/>",
	"vidro": "<path d='M3 21.5h18'/><path d='M12 21.5V14l-3-4 1.5-3-2-4.5M12 14l3.5-3.5-.5-3.5 2.5-4'/><path d='M9 10l-3.5 1'/>",
}

static var escala := 1.0  # pixels da janela por pixel da tela de 1600 × 900 (a `HudJogo` acerta a cada quadro)
static var _cache := {}


## A textura do ícone `nome` com `px` de lado na tela e traço `traco` (no desenho de 24).
static func tex(nome: String, px: float, traco := 1.6) -> Texture2D:
	var tam := maxi(4, roundi(px * escala))
	var k := "%s|%d|%.2f" % [nome, tam, traco]
	if _cache.has(k):
		return _cache[k]
	var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='24' height='24' viewBox='0 0 24 24' fill='none' stroke='#ffffff' stroke-width='%.2f' stroke-linecap='round' stroke-linejoin='round'>%s</svg>" % [traco, String(D.get(nome, D["lugar"]))]
	var img := Image.new()
	if img.load_svg_from_string(svg, tam / 24.0) != OK:
		push_warning("Icones: não deu para desenhar %s" % nome)
	var t: Texture2D = ImageTexture.create_from_image(img) if not img.is_empty() else PlaceholderTexture2D.new()
	_cache[k] = t
	return t


## O ícone `nome` centrado em `c`, com `px` de lado, na `cor`, e a sombra embaixo (como o `drop-shadow` dos rascunhos).
static func desenhar(ci: CanvasItem, nome: String, c: Vector2, px: float, cor: Color, traco := 1.6, sombra := true) -> void:
	var t := tex(nome, px, traco)
	var r := Rect2(c - Vector2(px, px) * 0.5, Vector2(px, px))
	if sombra:
		ci.draw_texture_rect(t, Rect2(r.position + Vector2(1.0, 1.5), r.size), false, Color(0, 0, 0, 0.55 * cor.a))
	ci.draw_texture_rect(t, r, false, cor)
