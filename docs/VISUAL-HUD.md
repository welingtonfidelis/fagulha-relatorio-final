# A fase visual: os menus e o HUD

A 2ª peça da fase visual (a 1ª foi a sonda e os drones, `docs/VISUAL-SONDA.md`). O pedido dele (2026-12-08): "vamos
começar, tira foto de todos, separadamente e vamos analisar como melhorar".

## 1. As fotos

`bash tools/fotos_telas.sh` tira todas e junta em `tools/capturas/telas/`, com a folha de contato em
`tools/capturas/telas_folha.png` (`tools/folha_telas.py`):

- **`menu_01` a `menu_08`:** a órbita, o jogo novo, as quatro abas dos ajustes e o arquivo da Terra, vazio e cheio.
  Saem dos bots `--foto-orbita`, `--foto-ajustes` e `--foto-arquivo`.
- **`descida_01` a `descida_08`:** a descida, que é a tela de carga, e o pouso.
- **`jogo_01` a `jogo_13`:** as telas de dentro do jogo, pelo bot `--foto-sonda --telas`:
  - o HUD na calma (a sonda crua e com tudo), perto de um lugar, na luta, com a mordida, no fim do estudo, no
    conserto e de noite;
  - o menu do conserto e das melhorias;
  - a pausa;
  - o corpo destruído;
  - a tela do fim, na derrota e na vitória.
- **`hud_01` a `hud_10`:** cada parte do HUD recortada, no tamanho real:
  - a experiência, a bússola, o estudo, o drone, os cartões, as notícias e a mira;
  - o quadro da sonda, as ordens da cruz e os botões.

## 2. O que está pior, em toda tela

1. **Não tem cara de jogo pronto.** Tudo usa a letra padrão da Godot. Os menus são listas de texto, sem moldura e sem
   ícone. Nada da sonda aparece na tela: nem o branco com laranja e grafite, nem as chapas chanfradas, nem a faixa
   ciano da mente.
2. **Texto demais, e repetido.** A mesma coisa aparece duas a quatro vezes:
   - **Perto de um lugar** (`jogo_03`), quatro vezes: a notícia "chegue perto e solte o drone", a linha embaixo da
     bússola, o "△ solta o drone · 45 s de estudo" no meio e o rodapé "solta o drone perto de um lugar".
   - **Corpo destruído** (`jogo_11`) aparece duas vezes, em laranja e em vermelho.
   - **As notícias** repetem a mesma linha ("os drones de apoio voltam" duas vezes, `jogo_07`).
3. **Texto solto no mundo.** As notícias, o nome do lugar, os avisos do meio e as ordens da cruz não têm fundo. No
   gelo e na areia eles somem:
   - o verde de "uma poça de resina" no branco (`jogo_08`);
   - o laranja do lugar na pedra (`descida_08`).
4. **Cor sem regra.** Sete cores mudam de sentido de uma tela para outra:
   - o laranja é título de notícia, alerta, munição acabando e lugar de nível 3;
   - o verde é lugar de nível 1, peça instalada e carcaça para ler;
   - o amarelo é a experiência, o ouro é a Terra, e o ciano é o drone e o estudo.
5. **Partes que se encavalam ou saem da tela:**
   - **Na pausa** (`jogo_10`):
     - o HUD inteiro continua aceso atrás;
     - "Sair do jogo" bate no quadro da sonda;
     - a lista dos botões sai pela direita ("teclado e mous").
   - **No menu do conserto** (`jogo_04`), a notícia do lugar aparece por baixo dele, à esquerda.
   - **Nos ajustes** (`menu_03` a `menu_06`), os números da direita ficam em cima da nave.
   - **Na sensibilidade da câmera,** "100%" aparece com a barra em 40% (a barra vai de 30% a 200%).
6. **A luta não tem hierarquia.** No meio da horda, a vida da sonda, a vida do drone, de onde vem a onda e o estudo
   disputam o olho com o que não importa ali: a experiência, a hora do dia e os estudos feitos.
7. **As ordens da cruz ficam em cima da sonda** (`hud_09`), no meio de baixo da tela, no corpo dela. Elas se misturam
   com as pernas e as armas.

## 3. Tela por tela

- **A órbita** (`menu_01`, `menu_02`) é a melhor tela hoje: o título tem força, e a nave e o planeta fazem o fundo. Falta:
  - o menu ter uma moldura do jogo;
  - o rodapé mostrar o botão do controle, e não só o do teclado.
  
  No canto de baixo à direita há uma silhueta pequena de nave que parece sobra.
- **Os ajustes** (`menu_03` a `menu_06`): as barras são linhas sem marcador, e a tela é vazia à esquerda e cheia de
  números em cima da nave à direita.
- **O arquivo da Terra** (`menu_07`, `menu_08`) é uma parede de texto:
  - as espécies não têm figura;
  - as linhas de "Desconhecida" ocupam o mesmo espaço das lidas;
  - os projetos, os lugares e os planetas se misturam na coluna da direita.
- **A descida** (`descida_*`) é bonita e não precisa de HUD. Só não diz que um botão pula, depois que tudo carregou.
- **O HUD na calma** (`jogo_01`, `jogo_02`) está limpo o bastante.
- **A bússola** (`hud_02`):
  - é uma caixa cinza com marcas pequenas;
  - a distância cai em cima das marcas ("197 m56", `jogo_07`);
  - não dá para ler o tamanho de uma horda de longe.
- **O quadro da sonda** (`hud_08`) é a parte mais bem resolvida (o botão, a arma e o estado), mas:
  - é todo texto;
  - com as sete armas, vira uma tabela;
  - os botões de baixo saem do quadro.
- **O estudo** (`hud_03`) e **o drone** (`hud_04`) são duas barras finas de estilos diferentes.
- **Os cartões** (`hud_05`) são bons: o fundo, a faixa da cor e o título grande. São o caminho para o resto.
- **O menu do conserto e das melhorias** (`jogo_04`) é uma lista de 25 linhas:
  - a explicação vem centrada embaixo do nome, desalinhada;
  - o custo não aparece no item;
  - "instalada" se repete;
  - os projetos fechados mal se leem.
- **A pausa** (`jogo_10`) tem os problemas do item 5 do §2, e a lista dos botões é um texto comprido.
- **O corpo destruído** (`jogo_11`) aparece duas vezes, e a câmera fica perdida no chão.
- **A tela do fim** (`jogo_12`, `jogo_13`) está bem organizada. Mas:
  - é o momento do nome do jogo (o relatório final) e parece uma lista de números;
  - a vitória e a derrota têm a mesma cara;
  - a notícia do jogo ainda aparece atrás.

## 4. Como melhorar (a proposta, para discutir)

**Uma língua só para a tela, tirada da sonda:**

- **A letra:** uma letra com caráter para os títulos e os números (técnica, um pouco estreita, com números de largura
  fixa para não pularem), e uma letra limpa para os textos.
- **As molduras:** painéis com os cantos chanfrados como as chapas da sonda, fundo grafite translúcido e um filete
  da cor do assunto. Os cartões de hoje já são quase isso.
- **As cores, cada uma com um sentido só:**

  | Cor | Sentido |
  |---|---|
  | branco | informação |
  | laranja | ação e botão (o laranja da sonda) |
  | ciano | a mente e o drone |
  | vermelho | perigo e dano |
  | ouro | a Terra (projetos, último estudo) |

  O verde sai, ou fica só para "pronto".
- **Ícones no lugar de palavras:** as armas, as ordens, os lugares e as espécies.

**Cada informação num lugar só:**

| Canto | O que fica |
|---|---|
| Em cima à esquerda | a missão (o estudo, o último estudo, a hora) |
| No alto, no meio | a bússola |
| Em cima à direita | o drone |
| Embaixo à esquerda | a sonda e as armas |
| Embaixo à direita | as ordens da cruz, fora da sonda |
| No meio | só o que pede ação agora, num cartão com o botão |

- As notícias viram cartões curtos com ícone, sem repetir o que já está na tela.

**O HUD que muda com a hora:**

- **Na calma:** a experiência, os estudos e a hora.
- **Na luta:** somem e dão lugar à vida, à munição e à onda.

**Os menus com a mesma moldura:**

- **As melhorias** viram cartões com ícone, custo e estado.
- **O arquivo da Terra** ganha abas (espécies com a figura do inseto, lugares, projetos e planetas).
- **A pausa** esconde o HUD e mostra os botões numa figura do controle.

**A tela do fim como o relatório do título:** um documento transmitido à Terra, com o carimbo "PLANETA ESTUDADO" ou
"SINAL PERDIDO", os números da partida e o que foi mandado. É onde o nome do jogo aparece.

**O próximo passo:** três caminhos em 2D, a mesma tela da luta e o mesmo menu das melhorias desenhados em cada um.
Depois da escolha, o jogo:

- **A. Telemetria:** o instrumento da sonda. Fica técnico, com chapas chanfradas, réguas, números de largura fixa e
  pouco brilho.
- **B. Relatório:** o arquivo da missão. Usa o papel escuro, as etiquetas, os carimbos e o texto datilografado nos
  menus, com o HUD bem discreto.
- **C. A mente:** o que o drone vê. É um holograma ciano, com linhas finas, cantos curvos e brilho, como o feixe do
  estudo.

Os erros do item 5 do §2 se consertam junto, no refazer de cada tela.
