# Roteiro de testes: a soltura e as pedras (relatório §340–§342)

## Ligar
- **No PC:** eu crio, com a build, o arquivo `cenarios` (vazio) na pasta do save:
  `~/.local/share/godot/app_userdata/Fagulha- Relatório Final/cenarios`. Para desligar, apague o arquivo.
- **No Mac:** o mesmo arquivo em `~/Library/Application Support/Godot/app_userdata/Fagulha- Relatório Final/cenarios`.
- No jogo, abra o medidor: **L1 e R1 juntos por 2 s** (ou F3). Com ele aberto, o direcional deixa de dar as ordens
  da sonda e monta os testes. A linha "testes no direcional" aparece no medidor, e a linha "soltura" conta os pulos.
  Fechando o medidor, o direcional volta ao normal.

## 1. A jaula no plano (direcional para cima)
1. Ande uns 3 m num lugar reto: a sonda precisa de rastro para pular.
2. Aperte **cima**: uma jaula laranja fecha em volta dela.
3. Empurre para a frente (esbarra) e depois para trás (esbarra).
4. **Esperado:** em 1 a 3 s ela pula uns 2,5 m para trás, para fora da jaula, e pousa cravada. Na linha "soltura" do medidor, 1 pulo.
5. **Cima** de novo tira a jaula.

Também na jaula, e estes **não podem pular**:
- só empurrar para a frente, por 10 s;
- só girar para os dois lados, sem andar.

## 2. O muro (direcional para baixo)
1. Aperte **baixo**: um muro laranja aparece 2,4 m à frente.
2. Empurre de frente por 10 s, depois em diagonal para os dois lados, e gire encostado nele.
3. **Esperado:** ela nunca pula, e a ré sai normalmente.
4. **Baixo** de novo tira o muro.

## 3. O morro de 80° (direcional para a esquerda)
1. Aperte **esquerda**: a sonda vai para o morro mais íngreme do planeta (81° no deserto de agora), um pouco acima,
   de frente para a descida.
2. Desça uns 3 s, aperte **cima** (a jaula) e empurre para a frente e para trás.
3. **Esperado:** ela pula de volta uns 2,4 m morro acima e pousa agarrada no morro.
4. Tire a jaula (**cima**) e desça por outro caminho: ela tem de andar.

## 4. As pedras de encosta (direcional para a direita)
Cada aperto leva a sonda ao alto da próxima das 8 pedras de encosta que prendiam antes da §340, de frente para ela.
Desça por cima da pedra.
- **Esperado:** ela passa por cima. Numa pedra alta, de penhasco, para na beira e sai de ré. A primeira é assim:
  12 m de altura.
- **Não pode:** ficar presa sem conseguir sair para lado nenhum.

## Se algo der errado
Abra o medidor ali mesmo e me diga. As linhas dele vão para o log (`MEDIDOR:`), junto com cada pulo
(`SONDA: presa em ...; pulou de volta ...`) e cada cenário (`CENARIOS: ...`).
