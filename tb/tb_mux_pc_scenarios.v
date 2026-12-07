// ============================================================================
//  Testbench do multiplexador do proximo PC
//
//  Os estimulos sao os enderecos reais do programa de ordenacao, nao valores
//  arbitrarios: cada linha corresponde a uma transferencia de controle que
//  acontece de fato durante a execucao.
//
//  Cada caso compara o valor obtido com o esperado. Se o modulo for alterado
//  para produzir saida errada, este testbench acusa.
// ============================================================================
`timescale 1ns / 1ps

module tb_mux_pc_scenarios;
    reg  [31:0] pc_plus_4, branch_target, jump_target, jr_target;
    reg  [1:0]  pc_src;
    wire [31:0] next_pc;

    integer erros = 0;

    mux_pc #(.DATA_WIDTH(32), .SEL_WIDTH(2)) dut (
        .pc_plus_4(pc_plus_4), .branch_target(branch_target),
        .jump_target(jump_target), .jr_target(jr_target),
        .pc_src(pc_src), .next_pc(next_pc)
    );

    task verifica;
        input [255:0] descricao;
        input [31:0]  esperado;
        begin
            #1;
            if (next_pc !== esperado) begin
                $display("  ERRO  %0s: obtido %h, esperado %h",
                         descricao, next_pc, esperado);
                erros = erros + 1;
            end else
                $display("  ok    %0s -> %h", descricao, next_pc);
        end
    endtask

    // ---- segunda instancia, com outra largura, para provar a parametrizacao
    reg  [15:0] p16, b16, j16, r16;
    reg  [1:0]  sel16;
    wire [15:0] saida16;

    mux_pc #(.DATA_WIDTH(16), .SEL_WIDTH(2)) dut16 (
        .pc_plus_4(p16), .branch_target(b16), .jump_target(j16),
        .jr_target(r16), .pc_src(sel16), .next_pc(saida16)
    );

    initial begin
        $display("");
        $display("== mux do proximo PC: as quatro origens do endereco ==");

        pc_plus_4     = 32'h00400044;   // execucao normal
        branch_target = 32'h00400080;   // destino de um beq do laco
        jump_target   = 32'h00401000;   // destino de um jal swap
        jr_target     = 32'h00400028;   // retorno de funcao, vindo de $ra

        pc_src = 2'b00; verifica("00 execucao normal (PC+4)",   32'h00400044);
        pc_src = 2'b01; verifica("01 desvio condicional tomado", 32'h00400080);
        pc_src = 2'b10; verifica("10 salto (j / jal)",           32'h00401000);
        pc_src = 2'b11; verifica("11 retorno de funcao (jr)",    32'h00400028);

        // as quatro entradas tem que ser realmente independentes: trocar uma
        // sem mexer no seletor nao pode alterar a saida escolhida
        pc_src = 2'b01;
        jump_target = 32'hDEADBEEF;
        verifica("entradas independentes: alterar jump nao afeta branch",
                 32'h00400080);

        // ---- parametrizacao -------------------------------------------------
        p16 = 16'h1111; b16 = 16'h2222; j16 = 16'h3333; r16 = 16'h4444;
        sel16 = 2'b00; #1;
        if (saida16 !== 16'h1111) begin
            $display("  ERRO  largura 16 bits, seletor 00: obtido %h", saida16);
            erros = erros + 1;
        end else
            $display("  ok    mesma logica com DATA_WIDTH=16, seletor 00");

        sel16 = 2'b11; #1;
        if (saida16 !== 16'h4444) begin
            $display("  ERRO  largura 16 bits, seletor 11: obtido %h", saida16);
            erros = erros + 1;
        end else
            $display("  ok    mesma logica com DATA_WIDTH=16, seletor 11");

        $display("");
        if (erros == 0) $display("RESULTADO: todos os casos passaram");
        else            $display("RESULTADO: %0d caso(s) falharam", erros);
        $display("");
        $finish;
    end
endmodule
