# Entrega final — tudo em um documento

**Avaliação:** 11/12/2026, 13:59h · apresentação de 15 minutos
**Estado em 07/12:** trabalho técnico concluído, 33 módulos, 323 casos aprovados

Este documento tem cinco partes:

1. [O que mudou de uma fase para outra](#1-o-que-mudou-de-uma-fase-para-outra) — a história do projeto em quatro etapas
2. [O que foi feito nesta quarta fase](#2-o-que-foi-feito-nesta-quarta-fase)
3. [Prompt da nova imagem](#3-prompt-da-nova-imagem-do-caminho-de-dados)
4. [FPGA: como gravar e o que demonstrar](#4-fpga-como-gravar-e-o-que-demonstrar)
5. [Roteiro da apresentação — 15 minutos](#5-roteiro-da-apresentação--15-minutos)
6. [Como cada uma deve commitar](#6-como-cada-uma-deve-commitar)

---

# 1. O que mudou de uma fase para outra

Esta é a seção para ler antes de apresentar. O professor viu as quatro
entregas separadas; a apresentação final precisa mostrar que elas são uma
coisa só.

## Fase 1 — do C ao binário

**O problema:** um processador não executa C. Executa palavras de 32 bits.

**O que foi feito:** a rotina de ordenação em C foi traduzida à mão para
assembly MIPS, e foi escrito um montador em Python que transforma esse
assembly nos 32 bits de cada instrução.

**O que ficou pronto:** `mem/programa.asm` com 63 instruções, e
`tools/assembler.py`, que produz `mem/programa.mif` para o Quartus e
`mem/programa.txt` para a simulação. São os mesmos bits em duas embalagens.

**A ideia que nasceu aqui:** os campos da instrução — `op rs rt rd shamt
funct` — não são uma convenção de notação. São fios físicos. Os bits 25–21
vão sempre para a primeira porta de leitura do banco de registradores,
qualquer que seja a instrução. Essa noção é o que torna o resto do projeto
compreensível.

## Fase 2 — o processador monociclo

**O problema:** executar aquelas instruções em hardware.

**O que foi feito:** o caminho de dados monociclo da Figura 4.17 do Patterson,
mais cinco blocos que o livro não tem e que o programa exige:

| bloco acrescentado | sem ele, o que quebra |
|---|---|
| mux do registrador destino | `addi` grava no registrador errado |
| mux da 1ª entrada da ALU | `sll` desloca pela quantidade errada — e **ordena lixo sem gerar erro** |
| cálculo do endereço de salto | não existem `j` nem `jal`; sem `jal`, não há chamada de função |
| 4ª entrada do mux do PC (`jr`) | a função nunca retorna |
| 3ª entrada do mux do dado escrito (`PC+4`) | `jal` salta sem deixar registro de onde voltar |

**O que ficou pronto:** 17 módulos, o processador executando o programa em
**406 ciclos**, e a demonstração na DE2-115.

**O que foi aprendido aqui, e que vale contar:** dois defeitos só apareceram
porque houve simulação. O ponteiro de pilha nunca era inicializado — o
programa funcionava por acidente, e numa memória de 8 palavras o vetor era
corrompido. E o reinício do contador de programa era síncrono, de modo que
nunca agiria na placa, porque o relógio derivado fica parado enquanto o botão
está apertado.

## Fase 3 — o pipeline

**O problema:** no monociclo, o período do clock tem que acomodar a instrução
mais lenta, o `lw`, que atravessa seis blocos em série. Uma soma simples
desperdiça o resto do ciclo.

**O que foi feito:** a execução foi dividida em cinco estágios, com quatro
registradores entre eles. Cinco instruções passam a executar ao mesmo tempo.

**O preço, e o trabalho real desta fase:** instruções que dependem umas das
outras passam a colidir. São três perigos, com três soluções diferentes:

| perigo | por que acontece | solução |
|---|---|---|
| **dados** | a instrução grava no 5º estágio mas lê no 2º | **encaminhamento**: puxar o valor direto de onde ele já está |
| **load-use** | o dado do `lw` só existe no fim do 4º estágio | **parada** de um ciclo — não há de onde encaminhar |
| **controle** | o desvio só é decidido no 3º estágio | **descarte** das duas instruções que já entraram |

**A decisão de projeto desta fase:** resolver o desvio no estágio EX e não no
MEM. No MEM seriam três instruções descartadas por desvio; no EX, duas. O EX
é onde o sinal `zero` da ALU nasce.

**O que ficou pronto:** 9 módulos novos, 2 modificados, o processador
executando o mesmo programa em **563 ciclos**, e um modelo independente em
Python que prevê o mesmo número.

## Fase 4 — fechar a verificação

**O problema:** a rubrica final pede *"os testes realizados para cada bloco
funcional"*. Sete blocos não tinham teste de verdade.

Os testbenches existiam e imprimiam valores, mas ninguém comparava. Se um
módulo passasse a produzir resultado errado, o `make` continuaria dizendo que
passou. Pior: dois deles **comparavam** mas imprimiam a reprovação com uma
palavra que o `make` não procurava — a falha seria silenciosa.

**O que foi feito:** detalhado na seção 2.

---

## A tabela que resume as quatro fases

| | Fase 1 | Fase 2 | Fase 3 | Fase 4 |
|---|---|---|---|---|
| entrega | 11/09 | 09/10 | 13/11 | 11/12 |
| assunto | montador | monociclo | pipeline | verificação |
| módulos Verilog | 0 | 17 | 28 | 28 |
| casos de teste | 0 | 158 | 258 | **323** |
| ciclos do programa | — | 406 | 563 | 563 |
| na FPGA | não | sim | sim | sim |

## O número que amarra tudo

```
monociclo   406 ciclos    CPI 1,00
pipeline    563 ciclos    CPI 1,40
```

Em ciclos o pipeline é **pior**. Isso não é defeito: o ganho do pipeline não
está na contagem, está no período de cada ciclo. O pipeline compensa se o
clock puder ser 1,40 vezes mais rápido — folgado para um caminho de seis
blocos dividido em cinco estágios.

**Dito com honestidade:** a equipe mediu ciclos, não frequência máxima. O
ganho em tempo absoluto não é afirmado, apenas a condição sob a qual ele
ocorre.

---

# 2. O que foi feito nesta quarta fase

## 2.1 Sete blocos ganharam verificação real

| módulo | antes | agora |
|---|---|---|
| `jump_address_calc` | imprimia | **6 casos** |
| `mux_alu_a` | imprimia | **6 casos** |
| `mux_pc` | imprimia | **7 casos** |
| `mux_write_data` | imprimia | **8 casos** |
| `mux_write_reg` | imprimia | **7 casos** |
| `mux_forwarding` | comparava, mas a falha era invisível | **7 casos** |
| `unidade_forwarding` | comparava, mas a falha era invisível | **18 casos** |

Os estímulos foram mantidos: são os endereços e valores reais do programa de
ordenação, que as autoras originais escolheram. O que mudou é que agora cada
um é comparado com o valor esperado.

Cada testbench ganhou também uma **segunda instância com outra largura** —
`DATA_WIDTH=16`, `REG_WIDTH=4`, `SHAMT_WIDTH=4` — que prova a parametrização
exigida pela rubrica. O caso mais bonito: com `REG_WIDTH=4`, o "último
registrador" que o `jal` escolhe vira 15 e não 31, porque o módulo usa
`{REG_WIDTH{1'b1}}` em vez de um 31 escrito à mão.

## 2.2 Um furo no Makefile

Os dois testbenches de forwarding imprimiam `FALHOU` quando reprovavam. O
Makefile procurava `ERRO`. **Uma reprovação real seria contada como
aprovação.**

Corrigido nos dois lados: os testbenches passaram a usar o formato da casa, e
o Makefile passou a conferir também o código de saída do simulador — uma
chamada a `$fatal` agora reprova o módulo, como deveria desde sempre.

## 2.3 Uma limitação declarada que não existia

Os relatórios das fases 2 e 3 declaravam:

> *o `jr` lê um registrador para decidir o endereço de volta. Se esse
> registrador tivesse sido escrito por uma instrução muito recente, haveria
> uma dependência que o nosso projeto não trata.*

**Está errado.** A dependência é tratada, e sempre foi, por três caminhos que
já existiam:

- a `control_unit` marca `usa_rs = 1` para o `jr`
- o destino do `jr` usa `ex_operando_a`, que é a saída **já encaminhada** do
  multiplexador de forwarding, e não o valor cru vindo do banco
- a `deteccao_hazard` enxerga o mesmo `usa_rs` e insere a parada no caso de
  `lw` seguido de `jr`

O programa de ordenação não exercita esses casos, porque os seus dois `jr`
leem `$ra` escrito muito antes. Por isso ninguém percebeu.

Foi escrito um programa de teste próprio, `mem/teste_jr.asm`, que exercita os
dois casos, e um testbench de integração, `tb/jr_hazard_tb.v`:

```
  ok    CASO 1: jr apos escrita na instrucao imediatamente anterior
  ok    o encaminhamento atuou com o jr no estagio EX
  ok    CASO 2: jr apos lw imediatamente anterior (load-use)
  ok    a parada de load-use ocorreu antes do jr do caso 2
  ok    a instrucao em PC=20 foi descartada
  ok    a instrucao em PC=24 foi descartada
```

**O relatório final tem que trocar a limitação declarada por esta prova.**

## 2.4 Teste de mutação: a prova de que os testes testam

Um teste que não falha quando deveria não é teste. Para provar que os sete
blocos agora estão cobertos de verdade, foi escrito `tools/teste_mutacao.sh`:
ele quebra cada módulo de propósito, roda o testbench, confere que ele
reprova, e restaura o arquivo.

```
$ bash tools/teste_mutacao.sh

  PEGOU    mux_pc                 troca branch por jump
  PEGOU    mux_write_reg          troca rt por rd
  PEGOU    mux_write_data         lw devolve a ALU
  PEGOU    mux_alu_a              estende shamt com uns
  PEGOU    jump_address_calc      endereco impar
  PEGOU    mux_forwarding         troca EX/MEM por MEM/WB
  PEGOU    unidade_forwarding     encaminha o endereco do lw
  PEGOU    jr_hazard              jr deixa de declarar que le rs
```

Oito mutações, oito detecções. **É o argumento mais forte que a equipe tem
para o item 4 da rubrica**, porque responde à pergunta que ninguém costuma
responder: como vocês sabem que os testes funcionam?

## 2.5 Estado final

```
$ make
33 modulo(s) com testbench, 323 caso(s)
todos passaram

$ make lint
33 modulo(s) elaboram sem erro
  32 arquivo(s): resets assincronos na forma que a sintese aceita
```

Nenhum módulo sem auto-verificação. Era o objetivo do plano desta fase.

---

# 3. Prompt da nova imagem do caminho de dados

O diagrama atual, `docs/mips_pipeline.png`, está correto mas desatualizado em
um ponto: o processador ganhou quatro portas de observação que a versão
apresentada não tinha, e que são justamente o que torna os perigos visíveis
na placa.

**Como usar:** mande o texto abaixo da linha para a ferramenta de geração de
imagem, anexando `docs/mips_pipeline.png` como referência de estilo.

---

Anexei o diagrama do caminho de dados de um processador MIPS com pipeline de
cinco estágios. Preciso de uma versão atualizada, **no mesmo estilo visual**:
fundo branco, cinco faixas verticais rotuladas IF, ID, EX, MEM e WB, quatro
barras cinza verticais entre elas (os registradores de estágio), blocos de
contorno preto para o que já existia, blocos laranja para o que foi
acrescentado, fios azuis para sinais de controle, fios laranja para parada e
descarte, fios pretos espessos da direita para a esquerda para os caminhos de
retorno, e o nome do arquivo `.v` em fonte monoespaçada ao lado de cada bloco.

Mantenha tudo que já está no diagrama. Acrescente apenas o seguinte.

**Um bloco novo, pequeno, no canto inferior direito**, com contorno laranja e
o rótulo «Observação». Ele não faz parte do caminho de dados: é um conjunto de
saídas que permitem ver o processador funcionando de fora. Desenhe quatro
fios saindo dele para a borda inferior da figura, rotulados:

```
escreveu_debug    houve escrita em registrador ou memória neste ciclo
stall_debug       parada de load-use neste ciclo
flush_debug       transferência de controle tomada neste ciclo
forward_debug     encaminhamento ativo neste ciclo
```

E quatro fios finos, pontilhados, entrando nesse bloco, vindos dos pontos de
onde cada sinal nasce:

- de `stall_debug` até a saída `segura_pc` do bloco **Detecção de hazard**
- de `flush_debug` até a saída `tomado` do bloco **Controle de flush**
- de `forward_debug` até as saídas `forward_a` e `forward_b` do bloco
  **Forwarding unit**
- de `escreveu_debug` até dois pontos: o sinal `reg_write` que sai da barra
  `MEM/WB`, e o sinal `mem_write` que entra na `Data memory`

Use linha pontilhada fina para esses quatro, para deixar claro que são
observação e não caminho de dados — nenhum deles influencia a execução.

Mantenha também as portas `endereco_debug` e `dado_debug` que já saem da
memória de dados, e aproxime-as visualmente do novo bloco, já que cumprem o
mesmo papel.

Formato: imagem única, horizontal, proporção aproximada 16:9, resolução alta
o suficiente para projetar e ainda ler os nomes dos arquivos. Sem sombra, sem
gradiente, sem ícone.

---

# 4. FPGA: como gravar e o que demonstrar

## 4.1 Os dois invólucros

| versão | processador | invólucro | pinagem |
|---|---|---|---|
| monociclo | `mips_monociclo.v` | `fpga/de2_115_top.v` | `quartus/pinos_de2_115.qsf` |
| pipeline | `mips_pipeline.v` | `fpga/de2_115_top_pipeline.v` | `quartus/pinos_de2_115_pipeline.qsf` |

A pinagem é byte a byte a mesma; só muda a linha `TOP_LEVEL_ENTITY`. O
arquivo do pipeline é gerado do outro por `make qsf`, para as duas não saírem
de sincronia.

**Para a defesa, use o pipeline.** O passo a passo completo do Quartus está em
`quartus/COMO-ABRIR.md`.

## 4.2 Resumo do Quartus

1. **New Project Wizard**, dentro de `quartus/`. Família **Cyclone IV E**,
   dispositivo **EP4CE115F29C7**.
2. **Add/Remove Files**: todos os `rtl/*.v`, mais `fpga/divisor_clock.v`,
   `fpga/botao_pulso.v`, `fpga/decodificador_7seg.v` e
   `fpga/de2_115_top_pipeline.v`. Não acrescente `fpga/de2_115_top.v` nem
   nada de `tb/`.
3. **Assignments → Import Assignments** → `quartus/pinos_de2_115_pipeline.qsf`.
4. **Device and Pin Options → Unused Pins → "As input tri-stated"**.
   Obrigatório — sem isso o Quartus dirige pinos ligados às memórias da placa.
5. **Start Compilation**, depois **Programmer** → USB-Blaster → Start.

Se a compilação reclamar de `Fmax`: é informação, não erro. O processador não
roda a 50 MHz, roda a 1,387 Hz, porque o clock passa pelo `divisor_clock`.

## 4.3 Os controles

| controle | função |
|---|---|
| `KEY[0]` | reinício |
| `KEY[1]` | avança um ciclo, em modo passo a passo |
| `SW[17]` | `0` relógio automático · `1` passo a passo |
| `SW[16]` | `0` mostra o vetor · `1` mostra o contador de ciclos |
| `SW[15]` | `0` ~6 min 46 s · `1` ~51 s |
| `SW[2:0]` | qual posição do vetor mostrar |

| mostrador | conteúdo |
|---|---|
| `HEX7`–`HEX5` | contador de programa, 12 bits em hexadecimal |
| `HEX4` | índice selecionado |
| `HEX3`–`HEX0` | valor de `v[i]`, ou o contador de ciclos |
| `LEDG[0]` | programa terminou |
| `LEDG[1]` | **parada de load-use neste ciclo** |
| `LEDG[2]` | **desvio tomado neste ciclo** |
| `LEDG[3]` | **encaminhamento ativo neste ciclo** |
| `LEDG[8]` | pisca com o relógio |

## 4.4 A demonstração, na ordem

Ensaie exatamente nesta ordem. São três minutos.

**Antes de começar:** `SW[17]=0`, `SW[16]=0`, `SW[15]=1`, `SW[2:0]=000`.

1. **Aperte e solte `KEY[0]`.** Em ~51 s o programa roda inteiro. Enquanto
   corre, gire `SW[2:0]` e mostre os valores trocando de lugar — é o vetor
   sendo ordenado ao vivo.
2. **Quando `LEDG[0]` acender**, percorra `SW[2:0]` de `000` a `111`. Os
   mostradores exibem **1, 2, 3, 4, 5, 7, 8, 9**.
3. **Vire `SW[16]` para 1.** Os mostradores passam a exibir `0233`, que é
   **563** em hexadecimal — o número da comparação com os 406 do monociclo.
4. **Vire `SW[17]` para 1** e aperte `KEY[0]`. Agora cada toque em `KEY[1]`
   avança um ciclo. **Conte os toques até o PC sair de 0:** são três. Nos
   dois primeiros o PC vai para 4 e para 8, que são as instruções buscadas
   antes de o `j main` ser resolvido, e descartadas em seguida.
   **No monociclo era um toque só. É o custo do desvio, visível no botão.**
5. **Continue apertando** e mostre `LEDG[2]` acendendo nos desvios,
   `LEDG[3]` nos encaminhamentos, e `LEDG[1]` nas duas paradas de load-use.

**Plano B:** se a placa falhar, `make run-mips_pipeline V=1` mostra o mesmo
no terminal, em dois segundos. Deixe um terminal aberto.

---

# 5. Roteiro da apresentação — 15 minutos

```
abertura          2 min   Jaide       as quatro fases
fase 1 e 2        3 min   Ana Clara   montador e monociclo
fase 3            4 min   Manuela     pipeline e os três perigos
fase 4            2 min   Ana Clara   verificação
demonstração      3 min   Jaide       FPGA ao vivo
fechamento        1 min   Jaide       números e trabalhos futuros
```

---

## ABERTURA — 2 min · Jaide

> Boa tarde, professor.
>
> A gente vai mostrar o projeto inteiro, porque ele foi feito em quatro
> etapas e só agora dá para ver que é uma coisa só.
>
> Na primeira a gente pegou a rotina de ordenação em C e traduziu para
> assembly MIPS, e escreveu um montador que transforma esse assembly em
> binário. Na segunda a gente construiu o processador monociclo que executa
> esse binário, e botou na placa. Na terceira a gente reorganizou esse mesmo
> processador em pipeline de cinco estágios. E nesta quarta a gente fechou a
> verificação.
>
> O programa é o mesmo nas quatro. O conjunto de instruções é o mesmo. O que
> mudou foi como o hardware executa.

**Mostrar os dois diagramas lado a lado, monociclo e pipeline.**

> E o número que resume o projeto é este: o monociclo executa o programa em
> 406 ciclos, o pipeline em 563. O pipeline gasta **mais** ciclos. A gente
> volta nisso no fim, porque é o ponto mais interessante do trabalho.

---

## FASES 1 E 2 — 3 min · Ana Clara

> A primeira fase foi do C para o binário.
>
> Um processador não executa C, executa palavras de 32 bits. Então a gente
> traduziu a rotina à mão para assembly, e escreveu um montador em Python que
> converte cada instrução nos seus 32 bits.
>
> O que a gente aprendeu aí, e que ajudou no resto todo, é que os campos da
> instrução não são notação. São fios. Os bits 25 a 21 vão sempre para a
> primeira porta de leitura do banco de registradores, seja qual for a
> instrução. O hardware extrai todos os campos sempre, em paralelo, e só o
> multiplexador certo usa o que importa.

**Mostrar o diagrama do monociclo.**

> A segunda fase foi construir o processador. A gente partiu do caminho de
> dados do livro e acrescentou cinco blocos que ele não tem.
>
> Cada um dos cinco a gente escolheu respondendo uma pergunta só: qual
> instrução do nosso programa deixaria de funcionar sem este bloco?
>
> O mais interessante é o multiplexador da primeira entrada da ALU. Ele
> escolhe entre um registrador e o campo de deslocamento da instrução. Sem
> ele o `sll` que multiplica o índice por quatro deslocaria pela quantidade
> errada — e o programa ordenaria lixo **sem gerar erro nenhum**. É o tipo de
> defeito que só aparece conferindo o resultado.

### Um detalhe que vale pontuar

> Dois defeitos a gente só achou porque simulou antes de embarcar.
>
> O ponteiro de pilha nunca era inicializado. O programa funcionava por
> acidente, porque os endereços negativos não colidiam com o vetor numa
> memória grande. A gente demonstrou numa memória de oito palavras: o vetor
> era corrompido.
>
> E o reinício do contador de programa era síncrono. Na bancada funcionava.
> Na placa nunca ia funcionar, porque o relógio é derivado e fica parado
> enquanto o botão de reinício está apertado — não existe borda para o
> reinício agir. A gente trocou por reinício assíncrono.

---

## FASE 3 — 4 min · Manuela

> A terceira fase é o pipeline, e é onde está o grosso do trabalho.
>
> O problema do monociclo é que cada instrução ocupa o processador inteiro
> durante um ciclo. O clock tem que durar o tempo da instrução mais lenta,
> que é o `lw`, e ele atravessa seis blocos em série. Uma soma simples
> desperdiça o resto do ciclo.

**Mostrar o diagrama do pipeline.**

> A gente dividiu a execução em cinco estágios, com um registrador entre cada
> dois. Agora cinco instruções rodam ao mesmo tempo, uma em cada estágio.
>
> Uma coisa que a gente não tinha percebido no começo: **os sinais de
> controle também têm que viajar.** A unidade de controle decodifica a
> instrução no segundo estágio, mas o sinal que manda gravar no banco só é
> usado no quinto. Então cada registrador carrega os dados e mais os sinais
> que ainda não agiram. É por isso que o registrador do meio é o maior — ali
> a instrução ainda carrega catorze sinais de controle.

### Os três perigos

> O preço do pipeline é que as instruções começam a brigar. São três
> situações diferentes e cada uma pede uma solução diferente.
>
> **A primeira é dependência de dados.** Uma instrução grava no quinto
> estágio mas lê no segundo. Se a seguinte precisa do resultado, ele ainda
> não foi gravado.
>
> A observação que resolve é que o valor **já existe** — está parado dentro
> de um registrador de estágio, esperando a vez dele. Então em vez de
> esperar, a gente puxa ele direto para a entrada da ALU. Isso é o
> encaminhamento. No nosso programa são 28 situações dessas.
>
> Tem um detalhe fino aí: quando a instrução adiante é um `lw`, o que está
> disponível é o **endereço** que a ALU calculou, não o dado. Se a gente
> encaminhasse, mandaria o endereço no lugar do valor.
>
> **E esse é o segundo perigo, o load-use.** Aqui não tem o que encaminhar: o
> dado ainda não saiu da memória. A única saída é parar o pipeline por um
> ciclo. No nosso programa isso acontece em exatamente dois pontos.
>
> Quando a gente para, três coisas acontecem juntas: o PC não avança, o
> primeiro registrador não atualiza, e o segundo recebe uma bolha. A terceira
> é a que importa — sem ela a instrução que ficou parada executaria duas
> vezes.
>
> **O terceiro é o perigo de controle.** Enquanto o processador não sabe se
> um desvio vai ser tomado, ele continua buscando as instruções seguintes.
> Quando a resposta sai, elas já entraram e têm que ser jogadas fora.

### A decisão de projeto

> Aqui a gente teve que escolher. Dava para resolver o desvio no quarto
> estágio, que é como o livro faz na primeira versão, ou no terceiro.
>
> **A gente escolheu o terceiro**, porque é ali que o sinal da ALU nasce. No
> quarto a gente jogaria fora três instruções por desvio; no terceiro, duas.
>
> Dava para resolver no segundo e jogar fora só uma, mas aí precisaria de um
> comparador próprio e mais encaminhamento. A gente deixou registrado no
> relatório como melhoria possível.

---

## FASE 4 — 2 min · Ana Clara

> A quarta fase não tem Verilog novo. Ela é sobre uma coisa que a gente
> descobriu lendo a rubrica desta entrega, que pede os testes feitos para
> cada bloco.
>
> **A gente tinha sete blocos sem teste de verdade.** Os testbenches
> existiam, rodavam e imprimiam os valores. Mas ninguém comparava. Se um
> desses módulos passasse a dar resultado errado, o `make` continuaria
> dizendo que passou.
>
> Pior: dois deles comparavam, mas imprimiam a reprovação com uma palavra que
> o nosso Makefile não procurava. Uma falha de verdade teria sido contada
> como aprovação.
>
> A gente converteu os sete e corrigiu o Makefile, que agora confere também o
> código de saída do simulador.

### A parte que vale mostrar

> Aí ficou a pergunta: como a gente sabe que os testes novos funcionam?
>
> A gente escreveu um script que **quebra cada módulo de propósito**, roda o
> testbench e confere que ele reprova.

**Rodar na hora:**

```bash
bash tools/teste_mutacao.sh
```

> Oito mutações, oito detecções. Um teste que não falha quando deveria não é
> teste.

### E uma coisa que a gente tinha declarado errado

> Nos relatórios anteriores a gente declarou uma limitação: que uma
> dependência de dados no registrador lido pelo `jr` não era tratada.
>
> **Estava errado.** A gente escreveu um programa de teste só para isso e
> descobriu que sempre funcionou: a unidade de controle marca que o `jr` lê
> aquele registrador, e com isso tanto o encaminhamento quanto a parada
> passam a valer para ele, como para qualquer outra instrução.
>
> O nosso programa de ordenação não exercitava esse caso, porque os dois `jr`
> dele leem o `$ra` escrito muito antes. Agora tem testbench permanente.

---

## DEMONSTRAÇÃO — 3 min · Jaide

Siga a seção 4.4 deste documento, na ordem.

O momento que vale pausar é o passo 4: contar os três toques do `KEY[1]` até
o PC sair de 0.

> No monociclo isso era um toque só. Esses dois toques a mais são as duas
> instruções que o pipeline buscou antes de saber que ia desviar, e jogou
> fora. É o custo do desvio, que a gente contou no papel e que dá para ver no
> botão.

---

## FECHAMENTO — 1 min · Jaide

**Rodar na hora:**

```bash
make
```

> Trinta e três módulos, trezentos e vinte e três casos, todos passando.

> E o número do começo. O monociclo faz o programa em 406 ciclos, o pipeline
> em 563. O pipeline gasta mais ciclos, e isso é esperado: ele acrescenta
> dois ciclos por desvio tomado e um por load-use.
>
> O ganho dele não é esse. O ganho é que cada ciclo pode ser mais curto. No
> monociclo o clock tem que durar o caminho do `lw`, seis blocos em série. No
> pipeline, só o estágio mais lento.
>
> A razão entre os dois é 1,40. Então o pipeline compensa se o clock puder
> ser 40% mais rápido, o que é folgado para um caminho dividido em cinco.
>
> **Mas a gente mediu ciclos, não frequência máxima.** A gente não rodou
> análise de temporização, então não afirma ganho em tempo absoluto — só a
> condição em que ele acontece.

> Para fechar, como a gente sabe que não foi sorte: a gente escreveu um
> modelo do pipeline em Python, separado do Verilog, que roda o mesmo binário
> e prevê quantos ciclos deveria levar somando as penalidades. Previu 563. O
> Verilog mediu 563.
>
> Isso é mais forte que o vetor sair ordenado. Se a gente estivesse tratando
> algum perigo errado, o vetor até poderia sair certo por coincidência — mas
> o número de paradas e de descartes não ia bater.

---

## Se ele perguntar

**"Por que o pipeline gasta mais ciclos?"**
> Porque ele acrescenta penalidade: dois ciclos por desvio tomado e um por
> load-use. O ganho está no período do clock, não na contagem.

**"Por que vocês resolveram o desvio no terceiro estágio?"**
> Porque é onde o sinal da ALU nasce. No quarto a gente jogaria fora três
> instruções, no terceiro só duas. Dava para resolver no segundo e jogar fora
> só uma, mas precisaria de comparador próprio e mais encaminhamento. Está
> registrado como melhoria possível.

**"E se precisar parar e encaminhar ao mesmo tempo?"**
> A parada tem prioridade. O registrador segura o valor em vez de descartar,
> porque segurar dá para desfazer e descartar não.

**"Como vocês garantem que todos os blocos estão testados?"**
> Todos os 33 têm testbench com comparação automática, e o Makefile falha se
> qualquer um reprovar. E a gente prova que os testes testam com o script de
> mutação: quebra cada módulo e confere que o teste acusa.

**"Está tudo parametrizado?"**
> Está. As larguras vêm de `parameter`. Em vários testbenches a gente
> instancia o mesmo módulo duas vezes com larguras diferentes para mostrar
> que funciona — com `REG_WIDTH=4`, por exemplo, o registrador que o `jal`
> escolhe passa a ser o 15 em vez do 31, porque o módulo não tem o número 31
> escrito à mão.

**"Qual foi a maior dificuldade?"**
> Entender que os sinais de controle precisavam viajar junto com a instrução.
> A gente montou os cinco estágios pensando só nos dados, e o processador não
> funcionava, porque o sinal de escrita chegava no estágio errado.

**"O que vocês fariam diferente?"**
> Teríamos escrito os testes com comparação desde o começo. A gente passou
> duas entregas com sete blocos que pareciam testados e não estavam.

---

# 6. Como cada uma deve commitar

O trabalho está todo no diretório, sem commit. A divisão abaixo segue a
responsabilidade de cada uma nas fases anteriores — cada uma commita os
arquivos da sua área, depois de **ler o que está commitando**.

Façam na ordem: Manuela, depois Ana, depois Jaide. Assim o histórico fica
coerente e não dá conflito.

O `make` só fecha em 323 no fim. No caminho ele dá outros números, e isso é
esperado:

| momento | `make` |
|---|---|
| antes de tudo (o que está commitado hoje) | 32 módulos, 257 casos |
| depois do push da Manuela | 32 módulos, 316 casos |
| depois do push da Ana | 32 módulos, 316 casos |
| depois do push do Jaide | 33 módulos, 323 casos |

O push da Ana não muda a contagem porque o `jr_hazard` só passa a ser
descoberto quando a linha `EXTRAS` do Makefile entra, no commit do Jaide.
Até ali, ela roda o teste dela à mão (está nas instruções dela).

## 6.1 Manuela — os testbenches dos blocos dela

São os cinco multiplexadores e o cálculo de salto das fases 2 e 3, mais os
dois de forwarding.

```bash
cd ~/Documents/UFAM/8-periodo/Arquitetura/Trabalho-1

git add tb/tb_jump_address_calc_scenarios.v \
        tb/tb_mux_alu_a_scenarios.v \
        tb/tb_mux_pc_scenarios.v \
        tb/tb_mux_write_data_scenarios.v \
        tb/tb_mux_write_reg_scenarios.v

git commit -m "Converte os testbenches dos multiplexadores para auto-verificacao

Os cinco testbenches imprimiam os valores obtidos mas nao os comparavam com
o esperado: um modulo com defeito passaria sem acusar. Agora cada caso
compara, e cada um ganhou uma segunda instancia com outra largura para
exercitar a parametrizacao.

jump_address_calc 6 casos, mux_alu_a 6, mux_pc 7, mux_write_data 8,
mux_write_reg 7."

git add tb/tb_mux_forwarding.v tb/tb_unidade_forwarding.v

git commit -m "Alinha a saida dos testbenches de forwarding ao formato da suite

Os dois ja comparavam esperado com obtido, mas imprimiam a reprovacao como
FALHOU, e o Makefile procura ERRO: uma reprovacao real seria contada como
aprovacao. Os 18 casos da unidade de forwarding tambem nao eram contados.

mux_forwarding 7 casos, unidade_forwarding 18."
```

## 6.2 Ana Clara — o teste do `jr` e a correção da limitação

```bash
cd ~/Documents/UFAM/8-periodo/Arquitetura/Trabalho-1

git add mem/teste_jr.asm mem/teste_jr.mif mem/teste_jr.txt tb/jr_hazard_tb.v

git commit -m "Adiciona teste de integracao para dependencia de dados no jr

Os relatorios anteriores declaravam que uma dependencia sobre o registrador
lido pelo jr nao era tratada. Nao e verdade: a control_unit marca usa_rs
para o jr, o destino usa a saida ja encaminhada do mux de forwarding, e a
deteccao_hazard insere a parada no caso de lw seguido de jr.

O programa de ordenacao nao exercita esses casos porque os seus dois jr leem
\$ra escrito muito antes. Este programa exercita os dois: encaminhamento de
distancia 1 e load-use. 6 casos."
```

## 6.3 Jaide — infraestrutura, FPGA e documentos

```bash
cd ~/Documents/UFAM/8-periodo/Arquitetura/Trabalho-1

git add Makefile tools/teste_mutacao.sh

git commit -m "Fecha dois furos na suite de testes e adiciona teste de mutacao

O Makefile ignorava o codigo de saida do simulador, entao uma chamada a
\$fatal nao reprovava o modulo. Passa a conferir.

Testbenches de integracao que nao pertencem a um modulo ganham a lista
EXTRAS, para serem descobertos como os demais.

teste_mutacao.sh quebra cada modulo de proposito e confere que o testbench
acusa: 8 mutacoes, 8 deteccoes. E a prova de que os testes testam."

git add fpga/de2_115_top_pipeline.v fpga/tb/de2_115_top_pipeline_tb.v

git commit -m "Corrige a ordem dos digitos do PC nos mostradores

Os mostradores ficam na placa na ordem HEX7 HEX6 HEX5 da esquerda para a
direita, e o digito mais alto do PC estava no HEX5: o PC 168 aparecia como
A 8 0 em vez de 0 A 8. Nenhum caso do testbench olhava esses digitos; agora
olha."

git add docs/plano-entrega-4.md docs/entrega-final.md \
        docs/prompt-relatorio-final.md docs/Relatorio-24.pdf
git add -u docs/

git commit -m "Atualiza a documentacao para a entrega final

Plano da 4a entrega, documento consolidado com a evolucao das quatro fases,
roteiro da apresentacao e instrucoes de FPGA. Remove os documentos das
entregas ja encerradas."
```

## 6.4 Conferir antes de entregar

```bash
make          # 33 modulos, 323 casos, todos passaram
make lint     # 33 modulos elaboram sem erro
git status    # nada pendente
git log --oneline -8
```

**Se o `make` não fechar em 323, não entregue.** Alguma coisa foi commitada
pela metade.
