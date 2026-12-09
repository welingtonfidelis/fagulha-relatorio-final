# A base: a fase visual (3ª peça)

A terceira peça da fase visual (`docs/PLANO-SONDA.md` §6). Ela segue o caminho de sempre:

1. o briefing;
2. a folha 2D com três caminhos;
3. a escolha dele;
4. os ajustes na folha até ele aprovar;
5. o 3D no jogo.

A sonda e o drone estão em `docs/VISUAL-SONDA.md`; os menus e o HUD, em `docs/VISUAL-HUD.md`.

## 1. O pedido

- **A base viva** (ele, 2026-12-08). O que ele quer ver:
  - robôs extratores entrando e saindo com os recursos;
  - outras máquinas e drones construindo e consertando;
  - o chão em volta pisoteado e amassado;
  - o lugar da base com mais cara de coisa feita.
- **Tudo só visual** (ele, 2026-12-08): "quando for reconstruir a base, não precisa contar nada, tudo é apenas
  visual". Os extratores, os coletores e o vai e vem não contam metal nem biomassa.
- **"Vamos pra base"** (ele, 2026-12-08), depois dos menus e do HUD.
- **Para depois, mas a forma tem de deixar lugar:**
  - a oficina de trocar o corpo da sonda (`PLANO-SONDA` §7);
  - o vídeo da sonda pousando e da base se montando, no lugar da tela de carga (`PLANO-SONDA` §6);
  - os prédios de personalização.

## 2. O que a base é na história e no jogo

**Na história** (`PLANO-SONDA` §1):

- A Terra mandou naves a vários planetas. Cada nave solta o equipamento de uma base que se constrói e trabalha
  sozinha.
- Robôs operários saem atrás de recursos e voltam.
- Prédios novos aparecem conforme a sonda ganha experiência.
- O jogador não manda em nada disso, e a base nunca é atacada.

**Onde o jogador a encontra:**

1. **No começo:** a sonda sai dela, da vaga a sudeste da porta.
2. **No conserto:** os dois drones de manutenção e o drone de carga saem dela e voltam.
3. **No corpo novo:** com o corpo destruído, o drone escaneador voa até ela, e 20 s depois sai um corpo novo. É a
   hora mais forte da base: a mente volta para casa.
4. **Na bússola:** a casinha. O nível dos lugares sobe com a distância dela.
5. **Depois:** a oficina e o vídeo do pouso.

O jogador passa pouco tempo nela. Ele a vê quase sempre de longe, voltando, e de perto na hora do corpo novo.

## 3. Como está hoje

As fotos são do bot `godot --path . -- --foto-sonda --base`, em `tools/capturas/base/`. Elas mostram a base de
cima, de três quartos, chegando pelo chão, de perto, dos dois lados, de costas, na vista do jogo e de noite.

| Peça | Hoje |
|---|---|
| O módulo | A cápsula de pouso: o corpo redondo e branco, de 7 m de largura e 7 m de alto (10 m com o mastro). Tem quatro pernas, dois tanques, a porta acesa com a rampa listrada, a faixa ciano, a faixa laranja e o farol vermelho no mastro. |
| A garagem e a tremonha | Coladas no módulo, a oeste e a leste. |
| O pouso do drone | Nas costas do módulo. |
| Os coletores | Dois, guardados na garagem. |
| As jazidas | 17 montes de cristal com luz; a mais perto fica a 34 m. |
| As fissuras | 7 rachaduras com brilho laranja. |

A sonda tem 4,5 m de largura, 5 m de comprimento e 4 m de altura. O módulo é quase do tamanho dela.

## 4. O que funciona e o que não

**Funciona:**

- as cores já são as da sonda: o branco quente, o grafite, o laranja e a faixa ciano;
- de perto, a porta acesa e a rampa listrada dizem "entrada";
- o farol vermelho no alto do mastro.

**Não funciona:**

- **Pequena demais.** Com 7 m de largura e quase a altura da sonda, de 30 m (a vista do jogo) ela parece um silo, não
  um lugar.
- **Parada.** Nada anda:
  - os coletores só saem para esvaziar extratores e montes de carcaça com digestor, e os dois saíram com o jogo
    antigo (relatório §162), então eles ficam na garagem para sempre;
  - os drones de manutenção só aparecem no conserto.
- **Sem chão.** O módulo fica num chão liso e limpo, sem marcas, trilhas, placas ou cabos. Não parece que alguém
  trabalha ali.
- **Não se lê de longe:**
  - de dia, ela some no horizonte;
  - de noite, é uma mancha laranja pequena.

  O drone voa para ela quando o corpo cai, mas ela não é o marco do mapa. Quem a acha é a bússola.
- **Não diz o que faz.** Nada mostra onde nasce o corpo novo, de onde saem os drones ou por onde o estudo vai à
  Terra.
- **Não cresce.** A história diz que aparecem prédios com a experiência; hoje ela é a mesma do começo ao fim.
- **O teto.** O cone de cima tem um brilho vermelho de chapa polida, que destoa do resto (foto 04).
- **Restos do jogo antigo:**
  - as jazidas e as fissuras eram recursos de prédios que não existem mais;
  - a garagem e a tremonha só fazem sentido com os coletores andando.

## 5. O que a base nova tem de dizer

1. **Casa, de longe.** Uma silhueta alta e só dela, com uma luz de farol que se veja do outro lado do mapa, de dia e
   de noite. O drone voltando tem um alvo, e o jogador também.
2. **Um lugar, não uma peça.** Várias vezes maior que a sonda, com espaço para ela parar dentro (a vaga hoje, a
   oficina depois).
3. **Viva** (o pedido dele):
   - os extratores indo e voltando das jazidas;
   - os drones voando entre as plataformas;
   - um guindaste ou braço trabalhando;
   - as luzes piscando e o vapor.

   Tudo só visual, sem contar nada.
4. **O chão conta a história:** as trilhas batidas até as jazidas, as marcas das patas, as placas de pouso, os cabos
   e o entulho da obra.
5. **Mostra o que faz:**
   - **o berço onde o corpo novo nasce:** o lugar mais importante, aonde a mente volta;
   - a plataforma dos drones de manutenção;
   - a antena que fala com a Terra.
6. **Cresce com a experiência** em quatro estágios: 0 no pouso, depois 1, 2 e 3. Cada estágio põe peças novas e
   nenhuma regra nova.
7. **Família da sonda:** a RECON-02, com o branco quente, o grafite, o laranja, o ciano da mente e a armadura em
   níveis.
8. **Barata:** 60 fps no PC; o Mac é a referência de PC fraco. As peças repetidas vão num MultiMesh, e há poucas
   luzes de verdade (o resto brilha pelo material).
9. **Deixa lugar** para a oficina de trocar o corpo e para a montagem do vídeo do pouso.

## 6. Os três caminhos

A folha é `tools/rascunhos_base.py` → `tools/capturas/base/folha_base.png`. Os desenhos saem do mesmo motor das
folhas da sonda (`tools/proposta_sonda.py`), com a sonda RECON-02 do jogo ao lado para dar a escala. Para cada
caminho, a folha mostra:

- a base pronta, de três quartos (o estágio 3);
- a planta, de cima, com as trilhas até as jazidas;
- a silhueta de noite, vista de longe;
- o pouso, no estágio 0.

**A. A nave que se abre.** O casco da descida pousa sobre seis pernas, como a sonda, e abre quatro pétalas até o
chão. Cada pétala vira uma plataforma:

- o berço do corpo novo, sob um pórtico;
- o pouso dos drones;
- a vaga da sonda, com a rampa;
- a doca dos extratores, com a tremonha.

A torre sobe com o mastro e o farol. Com a experiência, ganha o guindaste no alto, as aletas dos radiadores e a
segunda antena.

- **Dá:** uma silhueta só, que se lê de longe, e o vídeo do pouso pronto (a nave desce e se abre).
- **Custa:** pouco espaço para o vai e vem.

**B. O acampamento.** Módulos pequenos espalhados, ligados por calçadas e cabos:

- a cúpula da mente no meio, com o anel onde o drone encaixa;
- o hangar onde nasce o corpo, com o pórtico;
- as plataformas sextavadas dos drones;
- o silo dos extratores, com a esteira;
- os painéis e os radiadores;
- a torre de treliça com o farol.

A base cresce com cápsulas que caem da órbita e se desdobram em prédios; no chão ficam as crateras queimadas.

- **Dá:** um lugar de verdade, com muita vida e uma estação para cada coisa.
- **Custa:** mais peças, e a silhueta de longe depende da torre.

**C. A fábrica-mãe.** Uma máquina grande que trabalha:

- o corpo pesado sobre quatro pernas de plataforma;
- o pórtico com o guindaste longo, segurando o corpo novo no berço embaixo dela;
- a chaminé com vapor;
- a esteira que sobe da tremonha até a barriga;
- as baias dos drones no flanco.

Os extratores são primos pequenos da sonda, de seis patas, com o cesto de minério. No pouso, ela vem dobrada e se
levanta; com a experiência, ganha o segundo módulo, o radar e o braço.

- **Dá:** uma identidade forte, "o lugar que faz as sondas".
- **Custa:** o modelo mais pesado de fazer.

## 7. A escolha

Esperando a dele.
