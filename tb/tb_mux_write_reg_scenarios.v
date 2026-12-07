// ============================================================================
//  Testbench do multiplexador do registrador destino
//
//  Este multiplexador decide QUEM recebe a escrita. Errar aqui nao gera erro
//  visivel: o processador continua funcionando e grava no registrador errado.
//  Por isso cada caso e conferido.
// ============================================================================
`timescale 1ns / 1ps

module tb_mux_write_reg_scenarios;
    reg  [4:0] rt, rd;
    reg  [1:0] reg_dst;
    wire [4:0] write_reg_out;

    integer erros = 0;

    mux_write_reg #(.REG_WIDTH(5)) dut (
        .rt(rt), .rd(rd), .reg_dst(reg_dst), .write_register(write_reg_out)
    );

    task verifica;
        input [255:0] descricao;
        input [4:0]   esperado;
        begin
            #1;
            if (write_reg_out !== esperado) begin
                $display("  ERRO  %0s: obtido %0d, esperado %0d",
                         descricao, write_reg_out, esperado);
                erros = erros + 1;
            end else
                $display("  ok    %0s -> registrador %0d", descricao, write_reg_out);
        end
    endtask

    // segunda instancia, largura diferente, para provar a parametrizacao
    reg  [3:0] rt4, rd4;
    reg  [1:0] sel4;
    wire [3:0] saida4;

    mux_write_reg #(.REG_WIDTH(4)) dut4 (
        .rt(rt4), .rd(rd4), .reg_dst(sel4), .write_register(saida4)
    );

    initial begin
        $display("");
        $display("== mux do registrador destino: quem recebe a escrita ==");

        rt = 5'd8;    // $t0, campo rt da instrucao
        rd = 5'd9;    // $t1, campo rd da instrucao

        reg_dst = 2'b00; verifica("00 formato I (lw, addi) usa rt", 5'd8);
        reg_dst = 2'b01; verifica("01 formato R (add, sll) usa rd", 5'd9);
        reg_dst = 2'b10; verifica("10 jal grava no $ra, registrador 31", 5'd31);
        reg_dst = 2'b11; verifica("11 nao usado: saida segura em 0", 5'd0);

        // o valor 31 do jal nao pode depender das entradas
        rt = 5'd0; rd = 5'd0;
        reg_dst = 2'b10;
        verifica("jal continua escolhendo 31 com rt e rd em zero", 5'd31);

        // ---- parametrizacao -------------------------------------------------
        rt4 = 4'd3; rd4 = 4'd5;
        sel4 = 2'b01; #1;
        if (saida4 !== 4'd5) begin
            $display("  ERRO  REG_WIDTH=4, seletor 01: obtido %0d", saida4);
            erros = erros + 1;
        end else
            $display("  ok    mesma logica com REG_WIDTH=4, seletor 01");

        sel4 = 2'b10; #1;
        if (saida4 !== 4'd15) begin
            $display("  ERRO  REG_WIDTH=4, seletor 10: obtido %0d, esperado 15", saida4);
            erros = erros + 1;
        end else
            $display("  ok    REG_WIDTH=4: o 'ultimo registrador' vira 15, nao 31");

        $display("");
        if (erros == 0) $display("RESULTADO: todos os casos passaram");
        else            $display("RESULTADO: %0d caso(s) falharam", erros);
        $display("");
        $finish;
    end
endmodule
