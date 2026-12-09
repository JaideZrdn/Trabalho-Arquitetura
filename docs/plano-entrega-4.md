# Plano da 4ª entrega — avaliação final

**Prazo:** 11/12/2026, 13:59h. Atraso desconta 2 pontos.
**Escrito em:** 22/11/2026 — 19 dias de janela.
**Apresentação:** cerca de 15 minutos por equipe.

## Situação de partida

O hardware está pronto. Isto precisa ser dito logo, porque muda a natureza do
plano: **esta entrega quase não tem Verilog novo.**

- processador monociclo completo, com saltos, validado e embarcado na DE2-115
- processador em pipeline de cinco estágios, com os três perigos tratados
- 32 módulos com testbench, 258 casos aprovados
- dois invólucros de placa, um para cada processador, com projeto Quartus
- modelo de referência em Python que confere a contagem de ciclos
- relatório da 3ª entrega em redação

O que falta é consolidação: fechar os buracos de verificação, escrever um
relatório que cubra **todos** os blocos, gravar o vídeo e montar 15 minutos
de apresentação.

## A rubrica, item por item

| # | Exigência | Situação | O que falta |
|---|---|---|---|
| 1 | Integração e teste dos blocos funcionais | atendido | nada |
| 2 | Demonstração da execução de um programa no MIPS | atendido | ensaiar a demonstração ao vivo |
| 3 | Caminho de dados completo com pipeline **e perigos de controle** | atendido | nada |
| 4 | Relatório descrevendo **todos** os blocos, o código e **os testes de cada bloco** | parcial | **é o grosso do trabalho** |
| 5 | Vídeo da apresentação no YouTube | não feito | gravar |

### Por que o item 4 é o trabalho real

Leia o enunciado com atenção:

> *relatório técnico descrevendo **todos** os blocos funcionais do processador
> MIPS, código implementado e **os testes que foram realizados para cada bloco
> funcional** com o intuito de garantir o correto funcionamento do sistema.*

Os relatórios anteriores descreveram os blocos **daquela entrega**. Este tem
que cobrir os 32, cada um com a sua verificação. É um documento maior e de
natureza diferente — mais próximo de uma documentação de projeto que de um
artigo.

E é aqui que aparece o problema desta entrega.

## O ponto fraco: sete blocos sem verificação automática

Um relatório que promete "os testes realizados para cada bloco" não pode ter
sete blocos cujo teste é conferência visual. Hoje é o caso de:

```
jump_address_calc     mux_pc              mux_write_reg
mux_alu_a             mux_write_data      mux_forwarding
unidade_forwarding
```

Os testbenches existem e imprimem valor esperado e obtido lado a lado, mas
**ninguém compara**: se um deles passar a produzir resultado errado, o `make`
continua dizendo que passou. São os únicos blocos do projeto nessa situação.

Converter os sete em auto-verificação é a tarefa técnica de maior retorno
desta entrega. É pouco trabalho — a lógica a conferir já está escrita nos
`$display` — e fecha exatamente o buraco que a rubrica aponta.

**Meta: 32 módulos, 0 sem auto-verificação.**

## Uma limitação declarada que não existe

Os relatórios da 3ª entrega declaram, como limitação conhecida:

> *o `jr` lê um registrador para decidir o endereço de volta. Se esse
> registrador tivesse sido escrito por uma instrução muito recente, haveria
> uma dependência que o nosso projeto não trata.*

**Isso está errado, e o relatório final não pode repetir.** A dependência é
tratada, por dois caminhos que já existem:

- a `control_unit` marca `usa_rs = 1` para o `jr`, então a unidade de
  encaminhamento adianta o valor para ele como para qualquer outro operando
- o destino do `jr` usa `ex_operando_a`, que é a saída **já encaminhada**, e
  não o valor cru vindo do banco
- no caso de `lw` seguido de `jr`, a `deteccao_hazard` enxerga `usa_rs` e
  insere a parada, igual a qualquer outro load-use

Verificado em simulação com um programa de teste próprio: um `jr` cujo
registrador é escrito pela instrução imediatamente anterior acerta o alvo, e
um `jr` cujo registrador vem de um `lw` imediatamente anterior também acerta,
com a parada acontecendo. Os dois casos passam.

**Tarefa:** transformar esse programa em testbench permanente, e substituir a
limitação declarada por uma afirmação com prova. Trocar "não tratamos" por
"tratamos, e aqui está o teste" é das poucas coisas que melhoram uma nota
sem exigir hardware novo.

## O que NÃO fazer

Registrado de propósito, porque a tentação existe.

**Não mover a resolução de desvio para o estágio ID.** Economizaria 63 ciclos
e está documentada como melhoria possível. Mas exige comparador dedicado,
encaminhamento novo para o ID e um caso de parada inédito — e quebraria um
processador que hoje funciona, a duas semanas da entrega final. Fica no
relatório como trabalho futuro, que é onde ela vale pontos sem custar risco.

**Não acrescentar instruções ao conjunto.** A rubrica não pede.

**Não refazer os diagramas.** Os dois existem e estão corretos.

## Blocos de trabalho

### Trabalho técnico — 2 frentes pequenas

| tarefa | esforço | quem |
|---|---|---|
| sete testbenches convertidos para auto-verificação | 1 dia | Manuela |
| testbench permanente do `jr` com dependência de dados | 2 h | Ana Clara |

### Trabalho de documentação — o grosso

O relatório final parte do relatório da 3ª entrega e acrescenta a cobertura
completa. Estrutura sugerida:

```
I     Introdução e visão geral do projeto nas quatro etapas
II    Conjunto de instruções e programa de teste
III   Caminho de dados monociclo
IV    Caminho de dados com pipeline
V     Tratamento de perigos
VI    Desempenho: monociclo x pipeline
VII   Implementação em FPGA
VIII  Catálogo dos blocos funcionais        <- seção nova, é o item 4
IX    Verificação: método e resultados
X     Autoria
XI    Conclusão e trabalhos futuros
```

A **Seção VIII** é a que não existe nos relatórios anteriores. Formato
sugerido: uma entrada curta por bloco, agrupada por estágio, cada uma com
interface, função, parametrização e o teste que a cobre. Trinta e duas
entradas de um parágrafo cabem em quatro a cinco páginas; trinta e duas
entradas de uma página não cabem em lugar nenhum.

O código de cada bloco **não** entra inteiro no corpo. Entram os trechos que
carregam decisão: a condição do encaminhamento, a detecção de load-use, a
decisão de descarte, o parâmetro `BYPASS`, a forma do reset assíncrono. O
resto fica referenciado pelo repositório.

### Apresentação e vídeo

São 15 minutos, cinco a mais que a 3ª entrega, e o assunto é o projeto
inteiro e não só o pipeline. Isso muda o roteiro: a abertura passa a
percorrer as quatro etapas, e a demonstração ao vivo ganha peso, porque o
item 2 da rubrica pede explicitamente a execução de um programa.

O vídeo é da apresentação. Grave **depois** de ensaiar com o tempo medido.

## Divisão do trabalho

| Responsável | Tarefas |
|---|---|
| **Jaide** | Seções VI, VII e IX do relatório · integração do documento · projeto Quartus para a demonstração · fechamento da apresentação |
| **Manuela** | conversão dos sete testbenches · Seção VIII (catálogo dos blocos) · Seção IV |
| **Ana Clara** | testbench do `jr` · Seções II, III e V · revisão da limitação declarada |

Todos: ensaio da apresentação, gravação do vídeo, revisão cruzada do
relatório.

### Ponto de controle em 03/12

Oito dias antes. **Nessa data o relatório precisa estar com todas as seções
escritas, ainda que mal.** Um relatório inteiro e feio em 03/12 é recuperável;
três seções ótimas e quatro vazias em 09/12 não são.

É o mesmo mecanismo das entregas anteriores, e nas duas vezes em que a equipe
perdeu bloco foi por não ter ponto de controle com antecedência suficiente.

## Cartões do Trello

Listas mantidas: `A Fazer` → `Fazendo` → `Em Revisão` → `Concluído`.

### Fase A — fechar a verificação · até 29/11

1. **Auto-verificação em `jump_address_calc`** · *Manuela*
2. **Auto-verificação em `mux_alu_a`, `mux_pc`, `mux_write_reg`, `mux_write_data`** · *Manuela*
3. **Auto-verificação em `mux_forwarding` e `unidade_forwarding`** · *Manuela*
4. **Testbench do `jr` com dependência de dados** — os dois casos, distância 1 e load-use · *Ana Clara*
5. **Rodar `make` e registrar o número final de casos** — vai para o relatório e para a apresentação · *Jaide*

Checklist padrão dos cartões 1 a 4:

```
[ ] cada caso compara esperado com obtido
[ ] imprime "ok" por caso aprovado, "ERRO" por reprovado
[ ] o testbench falha se o modulo for alterado para produzir valor errado
[ ] contabilizado pelo make
```

O terceiro item é o que importa: **teste que não falha quando deveria não é
teste.** Quebre o módulo de propósito e confirme que o testbench acusa.

### Fase B — relatório final · até 06/12

6. **Seção VIII — catálogo dos 32 blocos funcionais** · *Manuela*
7. **Seções II e III — conjunto de instruções e caminho monociclo** · *Ana Clara*
8. **Seções IV e V — pipeline e perigos** · *Ana Clara e Manuela*
9. **Seções VI, VII e IX — desempenho, FPGA e verificação** · *Jaide*
10. **Seção XI — conclusão e trabalhos futuros**, com a resolução de desvio no ID · *Jaide*
11. **Revisão cruzada** — cada um lê a seção dos outros dois · *Todos*

### Fase C — apresentação e vídeo · até 10/12

12. **Roteiro de 15 minutos** — as quatro etapas, com a demonstração ao vivo · *Jaide*
13. **Projeto Quartus pronto e testado na placa** — para a demonstração não falhar · *Jaide*
14. **Ensaio cronometrado** — com os três presentes · *Todos*
15. **Gravação e publicação no YouTube** · *Todos*

### Fase D — entrega · 11/12

16. **Repositório com tudo commitado e `make` verde**
17. **Relatório em PDF enviado**
18. **Link do vídeo enviado**

## Riscos

| risco | mitigação |
|---|---|
| o relatório ficar para a última semana | ponto de controle em 03/12, com todas as seções escritas |
| a demonstração falhar na hora | projeto Quartus testado na placa até 10/12, e simulação como plano B |
| estourar os 15 minutos | ensaio cronometrado; a 3ª entrega estourou no papel e só foi percebido na revisão |
| bloco de um integrante não chegar | a Fase A termina em 29/11; o que não estiver pronto é redistribuído, não negociado |

## Estado do repositório em 22/11

Pendente de commit: as correções do invólucro de placa do pipeline, o
verificador de reset assíncrono e os documentos. Rodar `make` e commitar
antes de começar a Fase A, para que o ponto de partida seja reproduzível.
