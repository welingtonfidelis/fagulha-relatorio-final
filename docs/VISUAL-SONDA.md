# A sonda e o drone: o visual

O briefing de design da primeira peça da fase visual (PLANO-SONDA, "A fase visual"). O caminho é o de sempre:
a folha 2D com três caminhos, a escolha dele, os ajustes na folha até ele aprovar e só então o 3D.

Começado em 2026-12-08.

## 1. O que eles são

- **A sonda** é o corpo: o andador de seis patas que a Terra mandou para estudar o planeta. Ela anda, luta e carrega
  tudo o que o jogador compra.
- **O drone escaneador** é a mente, a "fagulha". Fica encaixado nas costas da sonda quase o tempo todo. Sai para
  estudar um lugar e voa em volta dele com o raio. Quando o corpo cai, ele voa para a base e entra num corpo novo.
  Quando ele cai, a sonda acaba ("sinal perdido").

Daí sai a ideia que guia as três folhas: **o drone é o coração da sonda.** Encaixado, ele é a peça mais viva do
corpo. Quando ele sai, o corpo fica com um buraco aceso, esperando.

## 2. O que o desenho tem de resolver

1. **Ser lida por trás e de cima.** A câmera fica 8 m atrás e 4 m acima. As costas e o teto são o que o jogador mais
   vê, e é ali que o desenho tem de ser mais bonito e mais claro: o drone no berço, as armas compradas e o estado do
   corpo.
2. **Não parecer inseto.** No meio da horda, a sonda tem de se separar dos insetos num relance. Eles são
   orgânicos, marrons e cheios de espinhos; a sonda precisa de formas feitas por gente e de uma cor que não exista
   neles.
3. **Destacar-se nos quatro chãos:** deserto vermelho, alagado escuro, gelo branco e floresta verde. Uma sonda toda
   branca some no gelo, e uma toda escura some no alagado.
4. **Ter lugar para tudo o que se soma.** As dez armas e as melhorias têm os lugares da §153, e cada caminho tem de
   acomodar tudo sem virar um amontoado:
   - na torre: as metralhadoras, os foguetes e o canhão;
   - atrás da torre: o berço do drone, com o morteiro em ferradura em volta;
   - na traseira: a aranha;
   - nas laterais de trás: os drones de apoio;
   - na barriga: as minas e o lança-chamas;
   - no corpo: a blindagem.
5. **O drone se lê de longe, voando**, a 10 a 20 m da sonda, contra o céu e contra o chão. A silhueta dele não pode
   lembrar os insetos que voam (o zumbidor e a vespa-bomba). O olho dele mostra a vida: azul inteiro, vermelho
   piscando ferido.
6. **Mostrar os estados:**
   - o drone fora, com o berço vazio aceso;
   - o corpo ferido;
   - a sujeira, que é outro passo da P6;
   - a noite, com o holofote, os faróis e as luzes da potência.

**O que não muda:** as seis patas e o andar em tripé, o tamanho (uns 3 m de alto e 4,4 m de comprido, com o chassi
da §153) e os lugares das armas. A cabine da frente sai, como já estava decidido. No lugar dela entra a "cara" da
sonda: os sensores da frente.

## 3. Os três caminhos

### A. Expedição: a ciência no lugar errado

- **A sensação:** um instrumento de laboratório, caro e cuidadoso, andando num planeta que quer comê-lo. O contraste
  com a horda é o que assusta.
- **A forma:**
  - o casco baixo e arredondado, como um módulo de pouso;
  - painéis térmicos brancos e manta dourada na barriga e nas juntas;
  - um mastro de instrumentos com a antena;
  - as patas finas, terminando em pés largos de pouso.
- **A cara:** um cacho de lentes, como os olhos de uma câmera.
- **As cores:** branco, dourado e preto, com faixas laranja de sinalização. As luzes são azuis.
- **O drone:** uma esfera branca com um anel de quatro turbinas e um olho grande. Encaixa numa cúpula aberta e fica
  olhando para a frente, como a cabeça da sonda.
- **O risco:** o branco no gelo. Por isso as faixas laranja e o dourado.

### B. Máquina de campo: a ferramenta que aguenta

- **A sensação:** uma máquina de trabalho pesada, que se conserta, se arranha e volta. Combina com os drones de
  manutenção e com a base viva.
- **A forma:**
  - o casco anguloso de chapas grossas parafusadas, com listras de perigo;
  - uma gaiola de proteção sobre a torre e os escapes;
  - uma lâmina na frente, para a pancada;
  - patas hidráulicas com os pistões à mostra, como as de uma escavadeira, e pés de garra.
- **A cara:** uma viseira de faróis.
- **As cores:** mostarda industrial, grafite e aço, com o preto das listras. As luzes são âmbar.
- **O drone:** uma caixa blindada com duas turbinas carenadas e uma fenda de visor. Encaixa num hangar com portas que
  abrem para cima, atrás da torre.
- **O risco:** o mostarda perto do deserto. Por isso o grafite nas costas e as listras.

### C. Caçadora: a forma do inimigo, feita pela Terra

- **A sensação:** uma predadora mecânica, baixa e esguia. A Terra copiou a forma dos insetos para caçá-los, e isso
  casa com uma horda mais assustadora mais tarde.
- **A forma:**
  - placas curvas em gomos, como a carapaça de um besouro;
  - patas longas e finas, com pontas de lâmina;
  - linhas de luz finas nas bordas das placas.
- **A cara:** um olho grande e único.
- **As cores:** grafite e branco-osso, com as linhas de luz azuis. Nada de marrom nem de vermelho, que são dos
  insetos.
- **O drone:** um núcleo de luz (a fagulha) dentro de três pétalas. As pétalas fecham para encaixar e abrem em voo,
  como hélices. Quando ele sai, a carapaça das costas fica aberta e acesa.
- **O risco:** a silhueta perto da dos insetos. As linhas de luz e o olho azul é que a separam.

## 4. A folha

`tools/visual_sonda.py` gera `tools/capturas/rascunho2d_visual_sonda.png`. Cada caminho tem:

- a sonda de lado, com tudo instalado;
- a sonda por trás, como a câmera vê;
- o drone encaixado e voando;
- um teste de leitura: a silhueta por trás nos quatro chãos.

**Ele escolhe um caminho, ou mistura** (por exemplo, o corpo de um com o drone de outro). A folha é ajustada até ele
aprovar, e só então vem o 3D.

**A sonda e o drone de hoje**, para comparar (ele pediu, 2026-12-08): vistas retas tiradas do jogo, sem perspectiva,
com luz de estúdio e fundo liso (frente, costas, topo, direita e esquerda). A sonda crua e com tudo instalado na mesma
escala, e o drone sozinho. `godot --path . -- --foto-sonda --vistas` tira as fotos (em `tools/capturas/vistas/`) e
`python3 tools/folha_vistas.py` monta `tools/capturas/vistas_sonda.png` e `vistas_drone.png`. Servem de novo depois do
3D, para o antes e o depois.

## 5. As decisões dele

- **2026-12-08, uma proposta nova em vez dos três caminhos:** ele pediu, só em 2D e de frente, costas, topo e dos dois
  lados, uma proposta nova com o contexto: a sonda vai a outro planeta avaliar uma colônia humana; o planeta é hostil,
  por isso as armas; o drone encaixado é o cérebro da operação e sai para escanear os lugares enquanto a sonda o protege.
- **2026-12-08, seguir pelo rascunho dele (RECON-02):** ele mandou um rascunho próprio, "RECON-02" (a torre como cabeça,
  o drone no peito como olho, seis patas grossas brancas e laranja) e perguntou se dava para seguir por ele. A avaliação:
  dá, e é melhor que "A sonda e a mente" na cara; mas as vistas dele não batiam entre si (duas "Frente", os dois lados com
  o canhão para o mesmo lado, o canhão de lado no topo, réguas diferentes), faltavam o drone visível por trás e o lugar
  das armas. Ele mandou passar a limpo, com uma mudança dele: **as metralhadoras nas laterais da torre, e o centro da
  torre vazio até o canhão ser desbloqueado.** A proposta "A sonda e a mente" fica de lado.
- **2026-12-08, a RECON-02 aprovada e a mente A:** depois da 3ª versão (a pata em níveis, a sapata de pouso), ele
  escolheu a mente **A (casco de chapas), sem a antena**, e mandou implementar: o 3D no jogo (§9).

## 6. A proposta "A sonda e a mente" (deixada de lado pela RECON-02)

Canvas: https://claude.ai/artifact/HpkRJDMUJkwc8xQFWocd9N (duas pranchas: a sonda e a mente). Os desenhos saem de
`python3 tools/proposta_sonda.py` (um modelo só de peças, projetado nas cinco vistas; SVG em `tools/capturas/proposta/`).

- **A ideia:** a torre virou uma **coroa de guarda** que gira em volta da mente; nada fica mais alto que o drone. Quando
  ele sai, o encaixe fica aceso (um buraco de luz visto por trás e de cima) e a coroa segue girando em volta do vazio.
- **O corpo:** módulo de pouso baixo, branco de instrumento, mais largo no meio; a cabine sai e a frente vira uma cara
  de instrumentos (visor de três lentes e faróis). Insígnia da missão nos flancos.
- **As patas:** seis, de pouso, com o joelho abaixo da coroa e pé largo (não ponta de inseto); coxa e caneleira brancas,
  canela grafite, juntas âmbar.
- **As armas** nos lugares que o jogo já usa: metralhadoras nas ombreiras da coroa (a esquerda no começo), foguetes por
  fora delas, canhão embaixo da mente, seis morteiros no deque de trás, lança-chamas no queixo, minas num tambor no rabo,
  a aranha presa na barriga e os drones de apoio nos flancos de trás. Antena do relatório à Terra e mastro do clima no
  rabo.
- **A mente:** esfera branca por cima e grafite por baixo, um olho só alto na frente (azul bem, vermelho ferida), a
  auréola do pulso na cintura, três turbinas em dutos (pousam na coroa), o escâner embaixo e a antena âmbar atrás.
- **As cores:** casco branco quente #e6e0d1, grafite #41454d, âmbar #eba32c nas juntas e no perigo, e a luz da mente
  #62e4ff só no drone e no encaixe.
- **Medidas:** a sonda com 4,5 m de comprimento com o canhão, 5,1 m de largura nas patas e 2,9 m de altura (a de hoje:
  4,6 × 4,7 × 3,6 m); o drone com 1,24 m nas turbinas e uma esfera de 0,5 m (o de hoje: anel de 0,66 m).

## 7. A RECON-02 a limpo (3ª versão, aprovada)

Canvas: o mesmo (https://claude.ai/artifact/HpkRJDMUJkwc8xQFWocd9N), pranchas "RECON-02 a limpo (2ª versão)" e
"RECON-02: a mente", à direita das duas da proposta anterior. Os desenhos saem de `python3 tools/recon02.py` (o mesmo
desenhista de `tools/proposta_sonda.py`; SVG em `tools/capturas/recon02/`, e as pranchas usam PNG em 2x de cada SVG,
porque os SVG passam de 7 MB). O desenhista tem os adesivos (`sobre`/`fora`): uma peça colada noutra aparece logo depois
dela quando olha para quem vê e some quando não; sem `fora`, sempre depois (as faixas, os frisos, as placas das canelas,
os joelhos colados nas canelas).

**1ª versão (2026-12-08, commit a6450ce):** o rascunho dele a limpo, com a mudança que ele pediu: as metralhadoras nas
laterais da torre e o centro vazio até o canhão. **Retorno dele:** gorda demais (a barriga rasparia no chão irregular),
os destacáveis (drones de apoio, aranha) deviam ir para as laterais, e faltava o detalhe do rascunho dele (pés, pernas,
juntas, armas, drone). O detalhe faltou no desenho: o desenhista montava a sonda de blocos lisos.

**2ª versão (commit c581b85):**

- **O corpo:** mais baixo e mais estreito (0,95 m de altura, 2 m de comprimento, 1,1 m de largura), com a **barriga a
  1,2 m do chão**. Faixa de junta com respiros no meio dos flancos, parafusos, placa da barriga.
- **Os destacáveis nos flancos**, em baias de moldura laranja: um **drone de apoio** de pé em cada flanco, na frente
  (quatro rotores para fora); a **aranha** de guarda dobrada no flanco direito, atrás; o **tambor das minas** no flanco
  esquerdo, atrás, com a calha que desce até perto do chão (as minas foram junto para a barriga ficar limpa e os lados
  ficarem iguais). Sem a melhoria, a baia fica vazia com as presilhas. Os morteiros seguem na mochila das costas.
- **A cabeça:** a torre gira sobre o pescoço com colar; frisos, luzes âmbar na frente, respiros e parafusos dos lados,
  escotilha com alça e lanternas atrás. Câmera (esquerda) e sensor (direita) do rascunho; no meio, o vão do canhão com a
  borda laranja e parafusos até o canhão (manto com parafusos, camisa furada, anel prata, freio de boca).
- **As metralhadoras** nas cápsulas das laterais: caixa de munição embaixo com etiqueta laranja, calha da fita, cano em
  feixe com furos de respiro, duas abraçadeiras, seis bocas. Sem a arma, a cápsula tem a tampa com quatro parafusos. Os
  foguetes em cima, com trincos e bordas laranja nos tubos.
- **A mente em casa:** o drone no octógono do peito (oito parafusos), faróis dos lados; a faixa da mente na frente e nas
  costas da torre acende com ele em casa.
- **As patas (refeitas na 3ª):** quadril com disco laranja de cubo e seis parafusos dos dois lados; braço com pistão
  laranja e haste prata, tirante escuro embaixo; coxa com faixa laranja e o atuador do joelho por baixo; joelho com
  discos. Na 2ª a canela era lisa e o pé tinha dedos; ver a 3ª abaixo.
- **O drone:** esfera de 0,52 m (0,6 m com os sensores), branca em cima e cinza embaixo, com frisos (dois anéis e quatro
  meridianos); o olho com aro grafite, lente azul, pupila e brilho, duas luzinhas laranja embaixo; sensores dos lados com
  aro laranja; grade de respiro atrás; dois jatos com aro prata (azuis voando); escâner embaixo; antena com luz laranja;
  a faixa do pulso acende com a melhoria.
- **As cores:** casco #ddd7c8 e laranja #dd7631 do rascunho, grafite #3e4146, prata #a3a9b1 nos anéis, a luz da mente
  #62e4ff só no drone e nas faixas.
- **Medidas:** 4,3 m de comprimento com o canhão (3,9 m sem ele), 4,5 m de largura nas patas, 3,0 m até o teto da torre
  e 3,7 m com o mastro, barriga a 1,2 m (a de hoje: 4,6 × 4,7 × 3,6 m).
- **No 3D:** o detalhe grande (juntas, pistões, dedos, armas, baias) vira peça de verdade; o miúdo (parafusos, frisos,
  respiros) parte vira textura e mapa de normais, para a sonda não pesar no PC.

**Retorno dele na 2ª:** a perna ainda pouco detalhada, faltavam sulcos e partes afundadas em níveis diferentes; o pé
do rascunho é uma base móvel um pouco curvada, como o trem de pouso de uma nave, com pistões, não dedos. O drone "parece
uma bola com alguns detalhes", não parece feito por gênios; ele aceita hélices se a esfera destoar dos drones de apoio.

**3ª versão (o que está no canvas):**

- **O desenhista** ganhou três ferramentas em `tools/recon02.py`: `bloco` (peça que muda de grossura e de lugar sem
  entortar, para os degraus), `painel` (relevo: brilho na borda de cima e sombra caindo embaixo; rebaixo: mais escuro,
  com a sombra da borda de cima e o brilho embaixo) e `sulco` (o risco fundo e o lábio que pega a luz). E em
  `tools/proposta_sonda.py` o `liso`: os gomos de um anel não têm contorno cada um, o conjunto ganha um contorno só.
- **A canela** como no rascunho: armadura de cima mais grossa com o painel em relevo e a placa laranja na frente, o
  rebaixo e o sulco dos lados; um degrau inclinado; a armadura de baixo recuada com o sulco que desce na frente e os
  rebaixos com respiros; a biqueira por cima do tornozelo com a faixa laranja; o **osso** grafite por dentro, com
  costelas, o pistão do joelho e a mangueira. A coxa e o braço também ganharam painéis e sulcos.
- **O tornozelo:** o cubo escuro com aro prata e pino laranja do rascunho.
- **O pé:** a **sapata de pouso** — sola escura em três gomos (reta no meio, subindo nas pontas, pontas laranja), a
  chapa grafite de cima curvada junto, cravos dos lados; gira no pino de uma dobradiça e dois **amortecedores** (corpo
  grafite, haste prata, olhais laranja) seguram as pontas, da biqueira e do osso.
- **Prancha nova "A pata de perto":** a pata do meio da direita sozinha, de perfil e de cara (250 px/m), o pé de
  perfil (420 px/m) e a sapata de cima.
- Medidas: 4,5 m de largura, 4,3 m com o canhão (4,0 m sem ele), 3,0 m até o teto da torre, barriga a 1,2 m.

## 8. A mente: três caminhos (ele escolheu a A, sem a antena)

`python3 tools/recon02_mente.py` (SVG em `tools/capturas/recon02_mente/`), prancha "RECON-02: a mente, três caminhos"
no mesmo canvas: cada caminho voando nas vistas de frente, direita, topo e costas (300 px/m) e encaixado no peito da
sonda (`sonda(..., mente=...)`). O drone do peito da prancha grande segue o antigo até ele escolher.

- **A. Casco de chapas** (0,52 m): a esfera do rascunho montada como máquina: chapas com folga sobre o miolo escuro
  (coroa, testa, bochechas com grade funda e sensor, placa de trás, cinto de 12 blocos grafite, fundo com o escâner),
  o olho num tubo de lente em degraus, dois jatos em naceles com aro laranja, a faixa do pulso na fresta da cintura.
  Fiel ao rascunho, encaixa como está; mas continua uma esfera.
- **B. Quatro hélices** (0,88 m aberta): corpo alongado branco em cima e grafite embaixo, espinha com a faixa do pulso,
  o olho numa bola de cardã debaixo do nariz, quatro hélices em dutos com borda laranja. Na doca os braços dobram e os
  dutos ficam de pé dos lados do corpo. Combina com os drones de apoio; é a mais comum.
- **C. Olho no anel** (0,63 m): a esfera do olho (branca em cima, grafite embaixo, lente grande) presa por dois pinos
  dentro de um anel branco com quatro marcas laranja que gira como um giroscópio; o lado de dentro do anel é a faixa do
  pulso; quatro dutos pequenos nas diagonais dão o voo. Encaixada, senta na frente do peito como um medalhão. A mais
  diferente; a mais delicada no 3D e na animação.
- **Recomendação:** C (parece obra de gênio e se lê de longe por trás, como a câmera vê a mente voando); B é a segura.
- **A escolha dele (2026-12-08):** a A, **sem a antena** da placa de trás (saiu do desenho). B e C ficam no script.

## 9. O 3D no jogo (2026-12-08)

**Sem Blender:** o desenho 2D já é um modelo 3D de peças convexas, então `python3 tools/recon02_glb.py` grava as mesmas
peças em `assets/armaduras/recon02.glb` (a sonda) e `assets/armaduras/mente.glb` (a mente A). A prancha e o jogo
saem do mesmo modelo e não se separam. Depois de rodar, a Godot importa (`godot --headless --path . --import`).

- **As juntas:** o desenho diz em que junta cada peça fica (`proposta_sonda.no(nome, pai, pivô)`): o `Casco` (pivô na
  linha dos quadris, a 1,62 m), a `Torre`, os `Berco_E/D` (sobem e descem) com a `Arma_E/D` fixa, os `Canos_E/D`
  (giram) e os `Foguetes_E/D`,
  o `Canhao` (no vão), e por pata o `Quadril`, a `Coxa`, a `Canela` e o `Pe` (FE, FD, ME, MD, TE, TD). As juntas
  descansam sem giro, como o `Andador` pede, e ele dobra as patas como antes.
- **Os pistões que cruzam uma junta** (o de dentro da canela, da coxa até ela; os dois amortecedores, da canela até a
  sapata) têm três estágios, `Pistao_<pata>_<n>_A/M/B`: o corpo grafite num lado, a haste prata no outro e a luva no
  meio; o `Andador` vira o corpo e a haste um para o outro a cada passo e põe a luva no meio (`_pistoes`). Medido
  andando, virando e correndo, o de dentro estica de 0,83 a 1,8 vez o parado e os amortecedores de 0,64 a 1,16: cada
  estágio tem 80% (o de dentro) e 60% (os amortecedores) do parado, e o pistão cobre de 1 a 3 vezes isso sem abrir vão.
  Só agachada (o corpo destruído) a sapata passa disso, e a ponta some dentro dela. Os que ficam numa peça só (o do
  braço, o atuador do joelho) vão junto dela.
- **As peças compradas** vêm todas no modelo e aparecem com `Andador.mostrar(id)` (`Andador.PECAS`): a metralhadora
  esquerda (e a caixa de munição dela; sem ela, a tampa), os foguetes, o canhão (sem ele, o vão com a borda laranja),
  os morteiros nas costas (sem eles, as chapas laranja), o bico das chamas no queixo, o tambor das minas, a aranha e os
  dois drones de apoio nas baias dos flancos.
- **As marcas** (pontos vazios do modelo): `Doca_Mente` (o encaixe no peito), `Canhao_Boca`, `Tubo_0..5` (o +Y sai do
  tubo), `Bico_Boca`, `Minas_Saida`, `Holofote` (a lâmpada da torre) e `Farol_E/D` (os faróis do peito). O jogo tira
  delas o lugar dos tiros, do drone e das luzes da noite.
- **Os destacáveis:** guardados, a aranha e os drones de apoio aparecem dobrados nas baias do modelo e o corpo deles
  some; saindo, o contrário (`SondaArmas._na_baia`). O corpo deles segue o de antes (fica para depois).
- **O drone** entra no peito pela frente (primeiro diante do encaixe, depois para dentro) e, guardado, inclina com o
  casco. A faixa da torre acende com ele em casa; fora, acende o fundo do encaixe vazio (`Andador.luz_mente`).
- **A mente A** no jogo: o olho, o fundo da lente e a pupila são materiais do drone (ferido, vermelho); a faixa da
  cintura acende com a melhoria do pulso; os jatos só aparecem voando.
- **As cores** vão nos vértices (a aspereza no alfa), num material só por junta (`chapa_maquina` com `cor_vertice`);
  o que brilha vai em materiais à parte, um por cor. No 3D o brilho e a sombra pintados da prancha saem (o relevo dos
  painéis tem 6 mm de verdade, o rebaixo fica escuro com a moldura); a normal é lisa onde as faces dobram menos de 38°.
  Os destroços enferrujam pelo shader (`ferrugem`), guardando o claro e o escuro de cada peça.
- **O tamanho:** a sonda tem 45 mil triângulos em 115 juntas e marcas, o drone 7 mil.
- **Conferido com as fotos do jogo** (`--foto-sonda --vistas`, a folha `tools/folha_vistas.py`; `--armas` com todas as
  armas em uso; o ciclo inteiro): as medidas batem com a prancha. Crua, depois do retorno da §9.1, ela tem 4,95 m de
  comprimento × 4,53 × 4,00 m.

### 9.1. O primeiro retorno dele no jogo (2026-12-08)

- **Curta demais para seis patas** (parecia que uma bateria na outra): o chassi esticou 1 m, meio metro em cada ponta
  (`ESTICA`). As patas da frente e de trás foram junto (quadris a ±1,30 m), o peito com o encaixe da mente e o bico
  também; as baias dos destacáveis ficam no meio, entre as patas (±0,65 m). No jogo, as esferas do casco que esbarram
  foram a ±1,2 m, o raio de presa do enxame a 2,3 m e a vaga do drone de carga meio metro para trás.
- **Os canos pareciam bater nos rolamentos dos joelhos** (o topo do joelho fica a 2,60 m e os canos estavam a
  2,46 m): a torre subiu 30 cm (`TORRE_SOBE`). Primeiro num pescoço mais alto; no 2º retorno ele pediu o corpo mais
  alto no lugar do pescoço, então o teto do corpo subiu os mesmos 30 cm (o corpo tem 1,24 m de altura, a barriga
  segue a 1,2 m do chão) e o pescoço voltou a ser o anel curto de antes. As chapas das costas e os morteiros subiram
  com o teto, e a vaga do drone de carga junto. O alto do corpo ficou liso; o detalhe vem depois, com ele. Os canos estão a 2,76 m e passam por cima dos joelhos com a torre virada para qualquer lado. Ainda podem
  cruzar um joelho com a arma bem baixa (-26°) e de lado. A sonda tem 4,00 m de altura.
- **A metralhadora fixa e o berço móvel:** cada lateral da torre tem um munhão: a base grafite na parede, o disco
  laranja e o eixo prata atravessando o vão até o berço (a parede fica a 13 cm dele). O berço (`Berco_E/D`) sobe e
  desce com a mira (`Andador.armas`). A metralhadora, a caixa de munição, a tampa (sem a segunda) e os foguetes vão
  presos nele.


### 9.2. O 3º retorno: as patas uma em cima da outra (2026-12-08)

"Notei que as pernas ficam uma em cima da outra enquanto anda." O passo de cada pata ia até `casa + vel × meio` e
crescia com a velocidade. Correndo, o pé de trás chegava no da frente. Agora o pé não se afasta mais que
`Andador.avanco_max` (0,55 m) do descanso. Quando ele iria mais longe, a passada encurta e a cadência sobe; a
velocidade fica a mesma.

| Andar | Menor folga entre pés vizinhos, antes | Depois |
|---|---|---|
| Reto, andando | 0,60 m | 0,93 m |
| Andando e virando | 0,28 m (45 quadros encostando) | 0,94 m |
| Correndo, 6 m/s | 0,23 m (122 quadros encostando) | 0,85 m |

- **Os pistões** esticam no máximo 1,51 vez o parado (antes, 1,83).
- **O preço:** mais passos por segundo. São 0,32 s por passo a 3,4 m/s e 0,18 s a 6 m/s, então há mais pisadas,
  mais som de passo e mais pancada do pé no enxame.

## 10. O corpo: três caminhos (2026-12-08, ele escolheu a A)

O pedido: "senti falta daquele rolamento cilindrico que conectava o corpo as pernas ao invés desses dois tubos [...]
o corpo agora está sem detalhes, é quase apenas um cubo esticado. Alguns detalhes do corpo anterior eram mais
agradáveis que o atual, consegue fazer uma proposta?"

**O rolamento** é o tambor de pé das casas dos quadris da sonda antiga (`tools/andador.py`). Em `tools/recon02.py`,
com `QUADRIL_TAMBOR = True`, o braço com os dois tubos sai e entram:

- o tambor grafite com a faixa laranja;
- a tampa laranja com o cubo e 8 parafusos;
- a plaqueta com a luz âmbar;
- o garfo grosso que leva à coxa.

Os três caminhos usam o tambor. O corpo virou uma função trocável (`CORPO`, hoje `corpo_atual`). A folha é gerada por
`python3 tools/recon02_corpo.py` em `tools/capturas/corpo/folha_corpo.png`. Cada linha da folha mostra a sonda em
três quartos e o corpo sem as patas, de frente, de trás e da direita. As medidas são as do corpo de hoje.

- **A. Armadura em níveis:** a caixa de hoje vestida como as pernas.
  - Em cima, um cinto de armadura em relevo, com a borda laranja e as placas separadas por sulcos.
  - Os tambores ficam em casas rebaixadas, com a prateleira grafite.
  - Na frente, uma testa inclinada com os faróis.
  - No teto, o colar e as chapas do convés; atrás, a escotilha listrada da sonda antiga.
- **B. Casco de nave:** a silhueta muda.
  - A barriga é estreita e a cintura larga, com a faixa laranja.
  - O peito e as costas são em rampa; os faróis e as setas ficam na rampa da frente.
  - Os tambores ficam sob sobrancelhas de chapa.
  - A saia grafite tem os respiros, e uma espinha com respiros corre no teto.
- **C. Chassi aparente:** o miolo grafite aparece entre placas brancas aparafusadas.
  - Um trilho com mãos-francesas segura os tambores.
  - A mangueira laranja corre no vão de cima.
  - No teto vai o corrimão prata; atrás, dois tanques de pé e a escotilha listrada.

**A decisão dele: "A armadura".** O que mudou:

- `corpo_a` e as peças dele (as baias, as chapas das costas, os faróis da testa, a escotilha e as lanternas) foram
  para `tools/recon02.py`.
- `CORPO = corpo_a` e `QUADRIL_TAMBOR = True`. O `corpo_atual` fica lá só para a folha (a linha "Hoje").
- O `recon02.glb` saiu de novo. Tem 50,6 mil triângulos (antes, 45 mil) e 115 juntas; as medidas não mudaram.
- O jogo não mudou: os nós `Quadril_*` são os mesmos, e o tambor gira em volta do próprio eixo quando a pata vira.
- **Os faróis da noite** agora saem da testa, a 2,12 m (antes, do peito a 1,92 m).
- **Com tudo instalado,** os morteiros encaixam no relevo de cima das costas, e a escotilha listrada fica embaixo deles.
  A aranha e as minas ficam nas baias, abaixo do cinto.
- **No bot** (`--foto-sonda`): o ciclo inteiro roda sem erro, com 74 a 75 fps no Mac, o mesmo de antes.

## 11. Os destacáveis: o drone padrão e a aranha (2026-12-08, ele escolheu o drone B e a aranha A)

O pedido: "vamos trabalhar agora nos destacaveis como drones e aranhas de suporte. Pros drones podemos criar um que
vai ser o padrao pra todo drone voador, mudando apenas a ferramenta que ele carrega e tamanho dele, por exemplo arma
ou equipamento de conserto ou carregar caixa de muniçao em um drone 1.5x maior".

As duas folhas saem de `python3 tools/destacaveis.py`, em `tools/capturas/destacaveis/folha_drones.png` e
`folha_aranha.png`. O desenhista é o mesmo das outras folhas, e as peças são montadas num referencial (`Ref`: centro,
escala e para onde olham). Assim o mesmo desenho serve voando, guardado de lado no flanco e 1,5 vez maior. Na sonda,
o desenho troca o `apoio` e a `aranha` de `tools/recon02.py` pelo caminho da linha.

### 11.1. O drone padrão

O corpo é um só, com o **engate** embaixo da barriga: o disco grafite com o anel laranja e quatro parafusos. A
ferramenta encaixa nele:

- **A arma** é o drone de apoio (`DroneApoio`, guardado na baia da frente de cada flanco): a metralhadora leve num
  garfo, com a caixa de munição laranja e a lente vermelha da mira.
- **A solda** é o drone de manutenção (`DroneManutencao`, vem da base): o braço de dois pedaços com a tocha acesa, os
  dois tanques de gás e o farol de trabalho.
- **A caixa de munição** é o drone de carga (`DroneCarga`), 1,5 vez maior: a caixa grafite com tampa branca,
  cantoneiras laranja, faixa de perigo, o desenho das balas e alças prata, presa por quatro cabos.

Os três caminhos:

- **A. Quatro dutos:** a caixa chanfrada, branca em cima e grafite embaixo, com um duto em cada canto. Mede
  0,64 × 0,61 m. As hélices ficam protegidas. Guardado, fica de pé no flanco, com os dutos para fora e a arma virada
  para o casco. A baia da frente cresce para o vão inteiro entre dois tambores (0,66 × 0,62 m).
- **B. Braços dobráveis:** o casco comprido com a espinha laranja, a bola da câmera no nariz e quatro braços com
  hélices abertas em juntas de dobradiça. É o maior voando (0,84 m). Guardado, os braços dobram junto do casco e ele
  deita na baia de hoje.
- **C. Um duto só:** um barril com o ventilador grande, as palhetas de direção embaixo, duas cápsulas dos lados e
  quatro pés. É o mais diferente da mente. Guardado, fica de pé num garfo que sai do flanco e segura as cápsulas; é o
  que mais sobra para fora.

O drone construtor da base também voa. Depois da escolha, ele pode virar o mesmo drone com a ferramenta de obra.

### 11.2. A aranha de guarda

Ela fica guardada na baia de trás do flanco direito, virada para trás. A folha mostra a aranha andando (um tripé no
ar), de cima, de frente e cravada. Mostra também a aranha guardada: sozinha, na sonda e de perto. Nos três caminhos,
a baia de trás da direita cresce para o vão entre os tambores.

- **A. A RECON pequena:** a sonda em miniatura.
  - O corpo é chanfrado, com a cinta laranja e os tamborzinhos dos quadris.
  - As coxas são brancas em armadura, e os joelhos têm o disco laranja.
  - As canelas são grafite com a luva branca e a ponta prata.
  - Guardada, dobra as patas embaixo e encosta a barriga no casco.
- **B. O disco cravador:** um disco baixo com o domo da torre no meio.
  - As seis patas são finas, de joelho alto acima do corpo, e têm pontas compridas para cravar.
  - Guardada, as patas fecham por cima como pétalas.
- **C. A torre com estabilizadores:** uma torre de vigia que anda.
  - A base é sextavada, com a coluna e a cabeça alta com a metralhadora.
  - Os seis estabilizadores (a viga que desce, o pistão laranja e a sapata redonda) abrem ao cravar.
  - Guardada, as vigas entram na base e a coluna encolhe.

Os três usam a mesma torre: a caixa branca, a metralhadora do lado direito, a caixa de munição laranja e a faixa
ciano da mente (quem mira é ela).

**Depois da escolha:** o desenho escolhido vai para `tools/recon02.py` (o guardado na baia) e para um `.glb` de cada
destacável, por `tools/recon02_glb.py`. Os scripts do jogo trocam as caixas cinza pelo modelo.

### 11.3. A escolha: o drone B e a aranha A, no jogo (2026-12-08)

A escolha dele: "drone B, aranha A (coloca o cano da arma na torre da aranha ao centro). Se nao fugir muito do
design, coloca a arma do drone e da aranha um pouco maior e uma caixa de muniçao em algum lugar que realistamente
faria sentido".

**Os desenhos escolhidos** ficam em `tools/destacavel.py`. A folha (`tools/destacaveis.py`), a sonda
(`tools/recon02.py`) e os modelos do jogo (`tools/recon02_glb.py`) usam esse arquivo.

- **As armas, 35 % maiores** (`ARMA_K`): a metralhadora do drone e a da torre da aranha.
- **A caixa de munição de cada arma** fica onde uma arma de verdade a teria. É uma caixa laranja de tampa grafite,
  com o fecho prata e a calha de alimentação até a janela da arma:
  - **no drone,** presa no lado esquerdo da arma, no garfo: sobe e desce com ela;
  - **na aranha,** presa no lado esquerdo da torre: gira com ela. A calha entra pela parede da torre.
- **O cano da aranha** sai do meio da frente da torre, por uma máscara grafite. A faixa ciano da mente fica logo
  acima do cano, e a lente do sensor fica à direita.

**Os modelos** (em `assets/armaduras/`, por `python3 tools/recon02_glb.py`):

- **`drone.glb`:** o drone B voando (3,7 mil triângulos). As juntas são o `Drone`, as quatro `Helice_*`, que giram
  no jogo, e a marca `Engate`.
- **As ferramentas do engate:**
  - `drone_arma.glb`: a junta `Arma` sobe e desce o cano, com a marca `Boca`;
  - `drone_solda.glb`: a marca `Bico`.
- **`caixa_municao.glb`:** a caixa de munição do drone de carga.
- **`aranha.glb`:** a aranha parada (7 mil triângulos). As juntas são a `Torre` (com a `Boca`), seis `Ar_Coxa_N` e
  seis `Ar_Canela_N` (com a marca do pé `Ar_Pe_N`), numeradas como as patas do `AranhaGuarda`.
- **A faixa da espinha do drone e a da torre da aranha** levam o material `luz_drone`. O jogo pinta esse material:
  com a carga, no drone, e com a vida, na aranha.

**Na sonda:**

- Os dois drones de apoio ficam deitados de lado nas baias da frente, com os braços dobrados.
- A aranha fica dobrada na baia de trás da direita, virada para trás. Essa baia cresceu para o vão entre os
  tambores (1,40–2,02 m de altura, 0,66 m de comprimento).
- As marcas `Apoio_D`, `Apoio_E` e `Aranha` ficam no meio de cada um, onde os do jogo pousam e decolam.
- A `recon02.glb` foi para 63,6 mil triângulos (eram 50,6 mil).

**No jogo:**

- **`DronePadrao`** (`scripts/jogo/drone_padrao.gd`) monta o drone padrão com a ferramenta e o tamanho de cada um:
  - **o de apoio:** a arma, 1×. O cano sobe e desce para o alvo, e a bala sai da `Boca`;
  - **o de manutenção:** a solda, 1× (era 0,8). O feixe sai do `Bico`;
  - **o de carga:** nada no engate, 1,5×. A caixa da folha (0,75 × 0,39 × 0,51 m) fica pendurada nos quatro cabos,
    do engate aos olhais da tampa;
  - **o construtor da base:** a solda, 1×.
- **A aranha** usa o modelo. A torre gira, e a bala sai da `Boca`. Cada pata segue o seu pé pela conta das duas
  peças: a coxa curta (0,17 m) e a canela comprida (0,54 m), com o joelho para cima e para fora.
  - **Os pés seguem a folha:** andando, ficam a 0,66 m para o lado e 0,40 m para a frente e para trás; cravada, a
    0,82 m e 0,52 m, com a ponta enfiada no chão; dobrada, ficam debaixo do corpo.
  - **O passo** ficou mais curto e mais rápido (0,17 m), porque ela é menor que a de cinza.

**As fotos de perto:** `godot --path . -- --foto-sonda --destacaveis` fotografa, sem o HUD, em
`tools/capturas/destacaveis/jogo/`:

- as baias dos dois flancos;
- a aranha andando, e cravada de frente, de lado, de três quartos e de cima;
- o drone de apoio de frente, do lado da caixa de munição e de baixo;
- o drone de carga com a caixa;
- o de manutenção soldando.


## 12. A torre numa bola: três caminhos (2026-12-09; ele não quis nenhum: a bola dele, §12.1)

A ideia dele: subir a torre de 15 a 25 cm e prendê-la ao corpo por uma bola, para que ela incline inteira um pouco
para cima, para baixo e para os lados; o canhão, que não tem berço, passa a apontar junto com a torre.

A folha (`python3 tools/recon02_junta.py` -> `tools/capturas/junta/folha_junta.png`) sobe a torre 20 cm, tira o
pescoço de hoje e desenha cada junta com a torre nivelada, 12° para cima, 12° para baixo e 12° de lado (de frente):

- **A · Bola à mostra**: a esfera de metal num colar aparafusado no teto, com a faixa laranja, e um pescoço curto da
  bola até a torre. A mais fácil de ler.
- **B · Saia sanfonada**: a bola escondida por um fole de borracha entre o anel do teto e o anel laranja da torre;
  protege da areia e do gelo, e a sanfona amassa de um lado e estica do outro.
- **C · Bola com pistões**: uma bola menor no meio e quatro pistões nas diagonais, iguais aos das patas.

No modelo do jogo (`tools/recon02.py`) a folha usa dois ganchos que o jogo não mexe: `PESCOCO` (o pescoço de hoje) e
`TORRE_EXTRA` (quanto a torre sobe a mais).

**No jogo, depois da escolha**: a torre ganha a inclinação (uns ±15°) além do giro; o canhão aponta com ela e a granada
continua indo em arco até o ponto mirado; as metralhadoras somam o berço por cima (a altura do tiro já é medida na
torre, §200 do relatório). Nas encostas a torre pode se nivelar sozinha até esse limite, como um estabilizador.

### 12.1 A bola dele (no jogo)

Ele desenhou a dele: só a bola entre a torre e o corpo, **sem anéis em cima ou embaixo**, e a torre só **para cima e
para baixo** (sem inclinar de lado), girando os 360° de antes. No modelo (`tools/recon02.py`, `BOLA`): a torre subiu
20 cm, a bola grafite tem 80 cm (era de 1 m; só a faixa do meio, de -52° a +52°: o resto fica dentro do corpo e da torre), a junta
`Torre` fica no meio da bola, e o assento antigo da torre no teto saiu. Folha 2D: `python3 tools/recon02_junta.py
--bola` -> `tools/capturas/junta/folha_bola.png`; fotos do jogo em `tools/capturas/junta/bola_3d.png`.

No jogo (`Andador.mirar`): a torre inclina de -20° a +20° até a altura da mira, o canhão vai com ela (saiu dos
berços), e as metralhadoras somam o berço por cima. O **mapa de depressão** (`Andador.DEPRESSAO_*`, medido pelo bot
`--foto-sonda --pecas --extremos`) diz o quanto cada uma desce em cada rumo: o canhão para nos joelhos das patas da
frente e do meio (só -7° nas diagonais); as metralhadoras só no corpo (teto, morteiros, aranha), para alcançar os
insetos nos pés. Relatório §202.

## 13. O corpo novo: três caminhos (2026-12-09; ele escolheu o B, ombros blindados, §13.1)

Da descrição e da imagem dele (`docs/referencias/corpo_recon02_mod.webp`). A folha `tools/recon02_corpo2.py` tem
três caminhos (relatório §204):

- **A**, como a imagem: casca chanfrada sobre a saia grafite, molduras redondas e engrenagem nos encaixes das patas,
  ombro sobre o tambor do meio.
- **B**, ombros blindados: o meio bem mais largo, e a casca com as quinas a 45°.
- **C**, o corpo de hoje vestido com os detalhes da imagem e a assimetria.

O anel dentado da torre fica de fora (a bola, §12.1). O desgaste vem no acabamento.

### 13.1 O B no jogo

O modelo é `recon02.corpo_b`. Ele está montado assim:

- **Casca:** clara, de quinas a 45° na planta, sobre a saia grafite.
- **Patas da frente e de trás:** encaixes redondos.
- **Ombros blindados do meio:** o miolo grafite vai até 0,80 m do meio e a armadura clara até 0,82 m. A face dos
  ombros tem uma engrenagem, e há pistões da saia até eles.
- **Tambor do meio:** 30 cm para fora, encaixado na face do ombro. As patas do meio ficam mais para fora que as outras
  (a ideia dele). Com o pé no ar, a coxa delas não dobra além de 40°.
- **Frente:** a caixa octogonal com o encaixe da mente e dois faróis.
- **Costas:** grades laranja, que somem com os morteiros; o bloco das mangueiras, o respiro e a caixa de serviço à
  direita.

Detalhes no relatório §205.

Depois, a pedido dele (§206):

- **Discos dos tambores:** saíram as molduras redondas e a engrenagem, que os tambores das patas atravessavam.
- **Anéis da bola:** um anel baixo e justo na bola, como uma borracha de vedação, no teto e embaixo da torre, com a
  base larga e na cor dos detalhes (`vedacao_bola`, §207–§208; os colares altos da §206 saíram pelo desenho dele).

## 14. A pele: a foto da chapa e as quinas gastas (2026-12-10, ele escolheu o B)

Ele perguntou se não era melhor pôr texturas na sonda e no drone. A pele vai por cima do material de hoje, que
guarda a cor de cada parte, o barro e a gosma. Começou pelo drone escaneador (a mente), com dois caminhos:

- **A, a foto:** a chapa pintada do Poly Haven (CC0), projetada pelos três eixos.
- **B, a foto + as quinas gastas:** a tinta gasta nas quinas vivas, mostrando o metal, pela distância às quinas que
  o modelo traz nos vértices (sem imagem assada).

Folha: `tools/capturas/pele/folha.png` (bot `--foto-sonda --pele`). Detalhes no relatório §248 e no PADRAO-MODELOS
§11. Ele escolheu o B ("vamos de b"). A sonda e os destacáveis (a aranha, os drones, as ferramentas e a caixa de
munição) ganharam a mesma pele: folha `tools/capturas/pele_sonda/folha.png` (bot `--foto-sonda --pele-sonda`).

