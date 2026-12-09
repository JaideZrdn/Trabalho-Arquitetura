# Prompt para o Prism escrever o relatório final

**Como usar.** Abra o relatório da 3ª entrega no Prism, anexe
`docs/mips_pipeline.png` e `docs/caminho_dados_mips-2.pdf`, e mande tudo
abaixo da linha divisória.

---

Você vai **editar** o relatório técnico existente para transformá-lo no
relatório final do projeto, não escrever um novo.

**Mantenha o documento como está em tudo que não for conteúdo:** mesmo
estilo, mesmo tom impessoal, mesma estrutura de seções em romano com
subseções em letra, mesmo padrão de tabelas, listagens e referências.

O que muda é o escopo. O relatório anterior cobria a 3ª entrega. Este cobre o
projeto inteiro, nas quatro etapas, e tem uma exigência nova que o professor
escreveu de forma explícita:

> *relatório técnico descrevendo **todos** os blocos funcionais do processador
> MIPS, código implementado e **os testes que foram realizados para cada bloco
> funcional** com o intuito de garantir o correto funcionamento do sistema.*

Isso significa que **nenhum dos 33 blocos pode ficar de fora**, e cada um
precisa ter o seu teste declarado. É o que a Seção VIII resolve.

Não invente nenhum dado. Todos os números estão aqui.

---

# TÍTULO E RESUMO

**Título:**

> Processador MIPS monociclo e com pipeline de cinco estágios: implementação
> em Verilog, verificação e síntese na FPGA Terasic DE2-115

Data: **Dezembro de 2026**.

**Resumo — reescrever.** Conteúdo:

Este relatório apresenta o projeto completo de um processador MIPS de 32 bits,
desenvolvido em quatro etapas: tradução do programa de teste para assembly e
construção de um montador; implementação do caminho de dados monociclo com
saltos e sua síntese na FPGA Terasic DE2-115; reorganização em pipeline de
cinco estágios com tratamento dos três perigos; e o fechamento da verificação.
Descrevem-se os 33 blocos funcionais, o código das decisões de projeto e o
teste que cobre cada bloco. A suíte reúne 323 casos, todos com comparação
automática entre valor esperado e obtido, e a sua eficácia é demonstrada por
teste de mutação: oito defeitos introduzidos deliberadamente, oito detectados.
A execução do mesmo programa consome 406 ciclos no monociclo e 563 no
pipeline, correspondendo a um CPI de 1,00 contra 1,40; a interpretação desse
resultado é discutida. A concordância entre um modelo de referência
independente escrito em Python e a medição em Verilog, ambos em 563 ciclos,
constitui a evidência principal de corretude.

**Palavras-chave:** processador MIPS, pipeline, perigos de dados,
encaminhamento, verificação funcional, teste de mutação, Verilog, FPGA

---

# I. INTRODUÇÃO

Reescrever para abranger o projeto inteiro. Apresente as quatro etapas em um
parágrafo cada, nesta ordem:

**Etapa 1.** Tradução da rotina de ordenação de C para assembly MIPS e
construção de um montador em Python que converte o assembly nas palavras de
32 bits. O montador produz dois formatos dos mesmos bits: `.mif` para o
Quartus e texto puro para `$readmemb` na simulação.

**Etapa 2.** Caminho de dados monociclo, com cinco blocos acrescentados ao
diagrama de referência do livro para suportar saltos e chamada de função.
Execução do programa em 406 ciclos e demonstração na DE2-115.

**Etapa 3.** Reorganização em pipeline de cinco estágios, com os três perigos
tratados: dependência de dados por encaminhamento, load-use por parada,
transferência de controle por descarte.

**Etapa 4.** Fechamento da verificação. Sete blocos possuíam testbench sem
comparação automática; foram convertidos, e a eficácia do conjunto foi
demonstrada por teste de mutação.

Mantenha o parágrafo sobre o Trello e o repositório. Reescreva o parágrafo de
organização do relatório conforme a estrutura abaixo.

---

# ESTRUTURA FINAL

```
I     Introdução
II    Conjunto de instruções, programa de teste e montador
III   Caminho de dados monociclo
IV    Caminho de dados com pipeline
V     Tratamento de perigos
VI    Desempenho: monociclo versus pipeline
VII   Implementação em FPGA
VIII  Catálogo dos blocos funcionais          <- seção nova, atende o item 4
IX    Verificação: método, resultados e teste de mutação
X     Declaração de autoria
XI    Conclusão e trabalhos futuros
```

As Seções III, IV, V, VI e VII já existem em alguma forma nos relatórios
anteriores. Aproveite o texto e ajuste. As Seções II, VIII e IX são novas ou
substancialmente reescritas.

---

# II. CONJUNTO DE INSTRUÇÕES, PROGRAMA E MONTADOR

Seção curta, uma página.

O processador implementa doze instruções: `add`, `sub`, `and`, `or`, `slt`,
`sll`, `addi`, `lw`, `sw`, `beq`, `bne`, `j`, `jal`, `jr`.

O programa de teste é uma ordenação por seleção que chama uma rotina de
troca, operando sobre um vetor de 8 posições inicializado com
`5 3 8 1 9 2 7 4`. Ao final o vetor contém `1 2 3 4 5 7 8 9`. São 63
instruções no código e 406 instruções executadas em tempo de execução.

Descreva o fatiamento dos campos como **Tabela I**:

| Bits | Campo | Destino no caminho de dados |
|---|---|---|
| 31–26 | `opcode` | unidade de controle |
| 25–21 | `rs` | banco de registradores, 1ª leitura |
| 20–16 | `rt` | banco de registradores, 2ª leitura |
| 15–11 | `rd` | mux do registrador destino |
| 10–6 | `shamt` | mux da 1ª entrada da ALU |
| 5–0 | `funct` | controle da ALU |
| 15–0 | imediato | extensor de sinal |
| 25–0 | `target` | cálculo do endereço de salto |

**Registre o ponto conceitual:** os campos se sobrepõem fisicamente. Os bits
15–11, 10–6 e 15–0 ocupam a mesma região da palavra. O hardware extrai os
três **sempre**, em paralelo, e apenas o multiplexador correto usa o que
interessa. Não existe "se for formato I, então extraia" — extrai-se tudo e
descarta-se o que não serve.

Sobre o montador: três funções de codificação, uma por formato. Registre que
a inicialização do ponteiro de pilha estava ausente no programa original e
que o defeito só foi evidenciado por simulação, conforme a Seção IX.

---

# III a VII — APROVEITAR O TEXTO EXISTENTE

Mantenha o conteúdo dos relatórios anteriores, com três ajustes.

**Figura 1** passa a ser `mips_pipeline.png`; **Figura 2**, o diagrama do
monociclo, referenciada na Seção III e novamente na Seção VI, na discussão do
caminho crítico.

**Seção VII (FPGA)** deve mencionar que os dois invólucros convivem no
repositório, com pinagens que diferem apenas na entidade de topo, e descrever
os três LEDs de perigo e o contador de ciclos em hardware da versão em
pipeline.

**Na Seção V**, substitua a limitação declarada sobre o `jr` pelo conteúdo da
Seção IX-D abaixo. O que estava escrito é falso.

---

# VIII. CATÁLOGO DOS BLOCOS FUNCIONAIS

**Seção nova. É o que atende o item 4 da rubrica.**

Formato: uma entrada curta por bloco, agrupada por estágio ou por função.
Cada entrada traz, em uma a três frases: a função do bloco, a sua
parametrização, e o teste que o cobre com o número de casos. **Não reproduza
o código dos blocos no corpo do relatório** — apenas os trechos que carregam
decisão de projeto, já citados nas Seções IV e V.

Trinta e três entradas de um parágrafo ocupam quatro a cinco páginas.
Trinta e três entradas de uma página não cabem em lugar nenhum.

Apresente ao final a **Tabela II**, completa:

| Bloco | Casos | O que o teste verifica |
|---|---|---|
| `alu` | 15 | cada operação, com valores tirados do programa real |
| `alu_control` | 10 | os quatro modos de decodificação da operação |
| `banco_registradores` | 13 | duas leituras simultâneas; escrita em `$zero` descartada; modo *write-first* |
| `control_unit` | 15 | o pacote completo de sinais para as 12 instruções |
| `extensor_sinal` | 12 | positivos, negativos e as duas bordas da faixa |
| `memoria_dados` | 12 | vetor, pilha e a porta de observação |
| `memoria_instrucoes` | 6 | conversão de endereço em bytes para índice de palavra |
| `pc` | 10 | contagem, saltos, retorno e reinício |
| `pc_com_habilita` | 9 | congelamento, reinício assíncrono e contagem |
| `shift_left_2` | 6 | os deslocamentos reais dos desvios do programa |
| `somador` | 9 | os dois usos: endereço seguinte e destino do desvio |
| `mux_alu_a` | 6 | registrador contra `shamt`; extensão com zeros; parametrização |
| `mux_alu_b` | 6 | um caso por tipo de instrução |
| `mux_pc` | 7 | as quatro origens do próximo endereço; independência das entradas |
| `mux_write_reg` | 7 | `rt`, `rd` e o registrador 31 do `jal`; parametrização |
| `mux_write_data` | 8 | ALU, memória e `PC+4`; ausência de extensão de sinal |
| `jump_address_calc` | 6 | montagem do endereço absoluto; bits altos vindos do PC |
| `reg_if_id` | 9 | retenção, limpeza e habilitação |
| `reg_id_ex` | 13 | travessia dos 14 sinais de controle e a bolha |
| `reg_ex_mem` | 9 | travessia de dados e de controle |
| `reg_mem_wb` | 8 | travessia até a escrita |
| `unidade_forwarding` | 18 | as três regras: prioridade, registrador zero e exceção do `lw` |
| `mux_forwarding` | 7 | as três origens do operando |
| `deteccao_hazard` | 7 | os dois casos reais de load-use do programa |
| `controle_flush` | 8 | as quatro condições de transferência de controle |
| `mips_monociclo` | 12 | processador inteiro executando o programa |
| `mips_pipeline` | 12 | processador inteiro, com contagem de ciclos |
| `jr_hazard` | 6 | dependência de dados sobre o registrador lido pelo `jr` |
| `divisor_clock` | 3 | razão de divisão exata |
| `botao_pulso` | 4 | repique de 6 transições gera 1 pulso |
| `decodificador_7seg` | 17 | os 16 dígitos |
| `de2_115_top` | 12 | conteúdo dos mostradores, posição por posição |
| `de2_115_top_pipeline` | 21 | mostradores, LEDs de perigo, contador e passo a passo |
| **Total** | **323** | |

---

# IX. VERIFICAÇÃO

## IX-A. Execução

Um único comando, `make`, a partir da raiz do repositório, descobre os
módulos, compila cada um com o seu testbench, executa e encerra com código de
erro se algum falhar.

**Resultado: 33 módulos com testbench, 323 casos, todos aprovados.**

## IX-B. Escolhas de método

Mantenha os parágrafos existentes sobre estímulos retirados do programa real
e sobre a inclusão das bordas. Acrescente:

**Parametrização verificada, não declarada.** Vários testbenches instanciam o
mesmo módulo duas vezes, com larguras diferentes. O caso mais ilustrativo é o
`mux_write_reg`: com `REG_WIDTH = 4`, o "último registrador" que o `jal`
seleciona passa a ser o 15 e não o 31, porque o módulo escreve
`{REG_WIDTH{1'b1}}` em vez do número 31.

**A bolha tem teste próprio.** O que torna a bolha inofensiva são os sinais de
escrita zerados; se um deles escapar, a instrução anulada grava. O testbench
ativa a limpeza com os sinais de escrita em 1 e verifica que as saídas saem
em 0.

## IX-C. Duas falhas no próprio método de verificação

**Esta subseção é importante e deve ser escrita sem atenuação.** Ela
demonstra revisão crítica, que vale mais do que a ausência de defeitos.

**Sete blocos possuíam testbench sem comparação automática.** Os testbenches
executavam e imprimiam os valores obtidos, mas não os confrontavam com o
esperado. Um módulo que passasse a produzir resultado incorreto continuaria
sendo reportado como aprovado. Os sete foram convertidos.

**Dois desses sete comparavam, mas a reprovação era invisível.** Eles
imprimiam a falha com a palavra `FALHOU`, enquanto o fluxo de verificação
procurava `ERRO`; além disso, o código de saída do simulador não era
consultado, de modo que uma chamada a `$fatal` também não reprovava o módulo.
Uma falha real teria sido contabilizada como aprovação. Corrigido nos dois
lados.

## IX-D. O teste de mutação

Corrigidos os testbenches, restava a pergunta de método: como demonstrar que
os testes novos detectam defeitos?

Foi escrito o script `tools/teste_mutacao.sh`, que para cada módulo substitui
uma linha por uma versão deliberadamente incorreta, executa o testbench,
verifica que ele reprova e restaura o arquivo original.

Apresente como **Tabela III**:

| Módulo | Defeito introduzido | Detectado |
|---|---|---|
| `mux_pc` | desvio passa a selecionar o destino de salto | sim |
| `mux_write_reg` | formato I passa a usar `rd` em vez de `rt` | sim |
| `mux_write_data` | `lw` passa a devolver o resultado da ALU | sim |
| `mux_alu_a` | `shamt` estendido com uns em vez de zeros | sim |
| `jump_address_calc` | endereço de salto deixa de ser múltiplo de 4 | sim |
| `mux_forwarding` | origem `EX/MEM` passa a entregar `MEM/WB` | sim |
| `unidade_forwarding` | o endereço calculado por um `lw` passa a ser encaminhado | sim |
| `control_unit` | o `jr` deixa de declarar que lê `rs` | sim |

Oito defeitos, oito detecções.

**Registre a conclusão metodológica:** um teste que não falha quando deveria
não é teste. A cobertura declarada em número de casos nada afirma sobre a
capacidade de detecção; o teste de mutação afirma.

## IX-E. Uma limitação declarada que não existia

Os relatórios das etapas anteriores declararam, como limitação conhecida, que
uma dependência de dados sobre o registrador lido pela instrução `jr` não era
tratada pelo projeto. **A afirmação era incorreta.**

A dependência é tratada por três mecanismos já existentes:

- a unidade de controle marca `usa_rs = 1` para o `jr`, de modo que a unidade
  de encaminhamento o considera como qualquer outra instrução que lê um
  registrador;
- o endereço de destino do `jr` é obtido da saída já encaminhada do
  multiplexador de forwarding, e não do valor lido diretamente do banco;
- a detecção de load-use consulta o mesmo `usa_rs` e insere a parada quando a
  instrução anterior é um `lw`.

O programa de ordenação não exercita esses casos, porque as suas duas
instruções `jr` leem `$ra`, escrito muito antes. Foi escrito um programa de
teste específico, `mem/teste_jr.asm`, com os dois casos — dependência de
distância 1 e load-use —, e o testbench de integração correspondente verifica
que ambos os saltos acertam o destino, que o encaminhamento atua com o `jr`
no estágio EX, que a parada ocorre, e que as duas instruções buscadas após o
`jr` são descartadas. Seis casos, todos aprovados.

## IX-F. O modelo de referência independente

Mantenha o conteúdo existente. O modelo em Python prevê 569 ciclos no total,
com a última escrita arquitetural no ciclo 563; a medição em Verilog resulta
em 563. Os valores coincidem.

Mantenha também o parágrafo sobre a correção da fase de amostragem do
testbench, que inicialmente reportava 562.

## IX-G. Defeitos encontrados por verificação

Apresente como lista, porque é o argumento de que a verificação serviu para
algo:

1. **Ponteiro de pilha não inicializado** (etapa 2). O programa funcionava por
   acidente; em uma memória de 8 palavras o vetor era corrompido.
2. **Reinício síncrono no contador de programa** (etapa 2). Nunca agiria na
   placa, porque o relógio derivado não apresenta bordas durante o reinício.
3. **Construção recusada pela síntese** (etapa 3). `if (reset || limpa)` em
   bloco com reset assíncrono: aceita pelo simulador, recusada pelo Quartus.
4. **Fase de amostragem incorreta no testbench** (etapa 3), que subcontava um
   ciclo.
5. **Ordem dos dígitos do PC nos mostradores** (etapa 4). O dígito mais
   significativo estava no mostrador à direita; o PC 168 aparecia como `A80`
   em vez de `0A8`.
6. **Sete blocos sem comparação automática** e **dois com reprovação
   invisível** (etapa 4), descritos em IX-C.

---

# X. DECLARAÇÃO DE AUTORIA

Mantenha o parágrafo que registra o trabalho colaborativo e acrescente a
divisão por responsabilidade principal, uma vez que o professor a solicitou.
Deixe explícito que indica responsabilidade por conjunto de módulos, não
trabalho isolado.

**Jaide Fernando de Carvalho Zardin.** Tradução do programa para assembly e
função de codificação do montador; os cinco blocos de memória e
registradores; os quatro registradores de estágio e o contador de programa
com congelamento; modo *write-first* no banco; integração dos dois módulos de
topo; invólucros de placa e projetos Quartus; infraestrutura de verificação.

**Manuela Lopes Figueira.** Os cinco multiplexadores e o cálculo do endereço
de salto da etapa 2; a unidade de encaminhamento e o multiplexador de
forwarding da etapa 3; os testbenches correspondentes, incluindo a conversão
para auto-verificação na etapa 4.

**Ana Clara Eid Freire.** ALU, controle da ALU e unidade de controle; detecção
de load-use e controle de descarte; reestruturação da decisão de desvio;
testbench de integração do `jr`.

Mantenha os parágrafos sobre o uso de inteligência artificial no mesmo tom
das etapas anteriores, e atualize a observação sobre o processo com os
defeitos listados em IX-G.

---

# XI. CONCLUSÃO E TRABALHOS FUTUROS

Retome, sem repetir literalmente:

- o projeto nas quatro etapas, de uma rotina em C a um processador em
  pipeline sintetizado em FPGA;
- os 33 blocos, 323 casos, e o teste de mutação como evidência de que a
  cobertura é real;
- a medição: 406 contra 569 ciclos, CPI de 1,00 contra 1,40, com o ganho
  residindo no período do clock e não na contagem;
- a concordância entre o modelo independente e a medição.

**Trabalhos futuros**, com números:

**Resolver os desvios no estágio ID.** Reduziria o descarte de duas
instruções para uma, ao custo de um comparador dedicado e de encaminhamento
adicional para o ID. Com 63 transferências de controle tomadas no programa, a
economia seria de 63 ciclos, levando o total de 569 para 506.

**Análise de temporização.** A equipe mediu contagem de ciclos, não frequência
máxima. Obter a `Fmax` de cada versão permitiria afirmar o ganho em tempo
absoluto, e não apenas a condição sob a qual ele ocorre.

**Estender o teste de mutação aos demais blocos.** Oito módulos foram
submetidos; aplicar o mesmo método aos 25 restantes daria medida de cobertura
para o projeto inteiro.

---

# REGRAS

- Não invente números. Todos os valores estão neste documento.
- Não afirme ganho de desempenho em tempo absoluto.
- Use "encaminhamento" como termo principal, com "forwarding" entre
  parênteses na primeira ocorrência; o mesmo para "parada (stall)" e
  "descarte (flush)".
- A Seção IX-C e a IX-E relatam erros da própria equipe. Escreva-as sem
  atenuação e sem autodepreciação: relate o defeito, como foi encontrado e
  como foi corrigido.
- Renumere figuras, tabelas e listagens e referencie todas no texto.
- Se exceder o limite de páginas, corte primeiro as entradas individuais da
  Seção VIII, mantendo a Tabela II completa. Não corte as Seções VI e IX.
