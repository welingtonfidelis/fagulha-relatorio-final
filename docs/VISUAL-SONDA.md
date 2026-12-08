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

(nada ainda)
