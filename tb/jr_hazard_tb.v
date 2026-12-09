// ============================================================================
//  Testbench de integracao: dependencia de dados no jr
//
//  Nao pertence a um modulo — exercita o processador inteiro com um programa
//  proprio, mem/teste_jr.asm, escrito justamente para os dois casos que o
//  programa de ordenacao nao produz.
//
//  CASO 1  o registrador lido pelo jr e escrito pela instrucao imediatamente
//          anterior. Resolvido por encaminhamento de EX/MEM.
//  CASO 2  o registrador lido pelo jr vem de um lw imediatamente anterior.
//          Encaminhar e impossivel; resolvido pela parada de load-use.
//
//  Em ambos, as duas instrucoes buscadas depois do jr precisam ser
//  descartadas — se executarem, $t1 ou $t2 valem 99 no fim.
// ============================================================================
`timescale 1ns/1ps

module jr_hazard_tb;

    reg         clk = 0;
    reg         reset;
    reg  [31:0] endereco_debug = 0;
    wire [31:0] dado_debug, pc_debug, instrucao_debug;
    wire        escreveu, stall, flush, forward;

    always #5 clk = ~clk;

    mips_pipeline #(
        .LARGURA(32), .PROF_INSTRUCOES(256), .PROF_DADOS(256),
        .ARQUIVO_PROGRAMA("mem/teste_jr.txt")
    ) dut (
        .clk(clk), .reset(reset),
        .endereco_debug(endereco_debug), .dado_debug(dado_debug),
        .pc_debug(pc_debug), .instrucao_debug(instrucao_debug),
        .escreveu_debug(escreveu), .stall_debug(stall),
        .flush_debug(flush), .forward_debug(forward)
    );

    // registradores que o programa usa como prova
    localparam T1 = 9, T2 = 10, T3 = 11, T4 = 12;

    integer erros = 0;
    reg viu_stall = 0, viu_forward_no_jr = 0;

    // o jr do caso 1 esta em PC=16; quando ele chega ao EX o encaminhamento
    // tem que estar ativo
    always @(posedge clk) begin
        if (stall)   viu_stall = 1;
        if (forward && dut.ex_jr) viu_forward_no_jr = 1;
    end

    initial begin
        $dumpfile("build/jr_hazard_tb.vcd");
        $dumpvars(0, jr_hazard_tb);

        $display("");
        $display("== dependencia de dados no jr ==");

        reset = 1;
        @(posedge clk); #1;
        reset = 0;

        repeat (60) @(posedge clk);
        #1;

        if (dut.banco.registradores[T3] !== 32'd7) begin
            $display("  ERRO  CASO 1: $t3 = %0d, esperado 7. O jr saltou errado quando",
                     dut.banco.registradores[T3]);
            $display("        o registrador foi escrito pela instrucao anterior.");
            erros = erros + 1;
        end else
            $display("  ok    CASO 1: jr apos escrita na instrucao imediatamente anterior");

        if (!viu_forward_no_jr) begin
            $display("  ERRO  o encaminhamento nunca ficou ativo com um jr no EX");
            erros = erros + 1;
        end else
            $display("  ok    o encaminhamento atuou com o jr no estagio EX");

        if (dut.banco.registradores[T4] !== 32'd8) begin
            $display("  ERRO  CASO 2: $t4 = %0d, esperado 8. O jr saltou errado quando",
                     dut.banco.registradores[T4]);
            $display("        o registrador veio de um lw imediatamente anterior.");
            erros = erros + 1;
        end else
            $display("  ok    CASO 2: jr apos lw imediatamente anterior (load-use)");

        if (!viu_stall) begin
            $display("  ERRO  nenhuma parada ocorreu; o load-use no jr nao foi detectado");
            erros = erros + 1;
        end else
            $display("  ok    a parada de load-use ocorreu antes do jr do caso 2");

        if (dut.banco.registradores[T1] === 32'd99) begin
            $display("  ERRO  $t1 = 99: instrucao buscada apos o jr nao foi descartada");
            erros = erros + 1;
        end else
            $display("  ok    a instrucao em PC=20 foi descartada");

        if (dut.banco.registradores[T2] === 32'd99) begin
            $display("  ERRO  $t2 = 99: instrucao buscada apos o jr nao foi descartada");
            erros = erros + 1;
        end else
            $display("  ok    a instrucao em PC=24 foi descartada");

        $display("");
        if (erros == 0) $display("RESULTADO: todos os casos passaram");
        else            $display("RESULTADO: %0d caso(s) falharam", erros);
        $display("");
        $finish;
    end
endmodule
