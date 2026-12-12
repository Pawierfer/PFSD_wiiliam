
`timescale 1ns/1ps

module tb_vending_fsm;

    reg clk = 0;
    reg rst = 0;

    reg c5 = 0;
    reg c10 = 0;
    reg sel = 0;
    reg can = 0;
    reg done = 0;

    wire Q2, Q1, Q0;
    wire idle, ready, dispense, change;

    wire [2:0] state;
    assign state = {Q2, Q1, Q0};

    // Modulo bajo prueba
    fsm_core dut (
        .clk(clk),
        .rst(rst),
        .c5(c5),
        .c10(c10),
        .sel(sel),
        .can(can),
        .done(done),
        .Q2(Q2),
        .Q1(Q1),
        .Q0(Q0),
        .idle(idle),
        .ready(ready),
        .dispense(dispense),
        .change(change)
    );

    // Reloj de 10 ns
    always #5 clk = ~clk;

    // Limpiar entradas
    task clear_inputs;
    begin
        c5 = 0;
        c10 = 0;
        sel = 0;
        can = 0;
        done = 0;
    end
    endtask

    // Avanzar un ciclo
    task step;
    begin
        @(posedge clk);
        #1;
    end
    endtask

    // Comprobar estado
    task expect_state;
        input [2:0] expected;
        input [255:0] label;
    begin
        if (state !== expected) begin
            $display("ERROR: %0s", label);
            $display("Esperado: %b | Obtenido: %b",
                     expected, state);
            $fatal(1);
        end
        else begin
            $display("PASS: %0s | Estado: %b",
                     label, state);
        end
    end
    endtask

    initial begin

        $dumpfile("tb_vending_fsm.vcd");
        $dumpvars(0, tb_vending_fsm);

        $display("================================");
        $display(" INICIO DE PRUEBAS VENDING FSM");
        $display("================================");

        // PRUEBA 1: RESET
        clear_inputs();
        rst = 1;
        step();
        expect_state(3'b000, "Reset -> IDLE");
        rst = 0;

        // PRUEBA 2: MONEDAS
        c5 = 1;
        step();
        clear_inputs();
        expect_state(3'b001, "Moneda 5");

        c5 = 1;
        step();
        clear_inputs();
        expect_state(3'b010, "Acumulacion 10");

        c10 = 1;
        step();
        clear_inputs();
        expect_state(3'b100, "Acumulacion 20");

        // PRUEBA 3: MANTENER ESTADO LISTO
        step();
        expect_state(3'b100, "Mantener LISTO");

        // PRUEBA 4: SELECCIONAR PRODUCTO
        sel = 1;
        step();
        clear_inputs();
        expect_state(3'b101, "Seleccion -> DISPENSAR");

        // PRUEBA 5: MANTENER ENTREGA
        step();
        expect_state(3'b101, "Mantener DISPENSAR");

        // PRUEBA 6: FINALIZAR ENTREGA
        done = 1;
        step();
        clear_inputs();
        expect_state(3'b000, "Finalizar entrega");

        // PRUEBA 7: RUTA ALTERNATIVA
        c10 = 1;
        step();
        clear_inputs();
        expect_state(3'b010, "Insertar moneda 10");

        c5 = 1;
        step();
        clear_inputs();
        expect_state(3'b011, "Acumulacion 15");

        c5 = 1;
        step();
        clear_inputs();
        expect_state(3'b100, "Acumulacion 20");

        // PRUEBA 8: CANCELACION
        can = 1;
        step();
        clear_inputs();
        expect_state(3'b110, "Cancelar compra");

        // PRUEBA 9: MANTENER DEVOLUCION
        step();
        expect_state(3'b110, "Mantener DEVOLUCION");

        // PRUEBA 10: FINALIZAR DEVOLUCION
        done = 1;
        step();
        clear_inputs();
        expect_state(3'b000, "Finalizar devolucion");

        // PRUEBA 11: CANCELAR CON CREDITO 5
        c5 = 1;
        step();
        clear_inputs();

        can = 1;
        step();
        clear_inputs();
        expect_state(3'b110, "Cancelar con credito 5");

        done = 1;
        step();
        clear_inputs();

        // PRUEBA 12: CANCELAR CON CREDITO 10
        c10 = 1;
        step();
        clear_inputs();

        can = 1;
        step();
        clear_inputs();
        expect_state(3'b110, "Cancelar con credito 10");

        done = 1;
        step();
        clear_inputs();

        // PRUEBA 13: CANCELAR CON CREDITO 15
        c5 = 1;
        step();
        clear_inputs();

        c10 = 1;
        step();
        clear_inputs();

        can = 1;
        step();
        clear_inputs();
        expect_state(3'b110, "Cancelar con credito 15");

        done = 1;
        step();
        clear_inputs();

        // PRUEBA 14: VERIFICAR SALIDAS
        if (idle !== 1'b1 ||
            ready !== 1'b0 ||
            dispense !== 1'b0 ||
            change !== 1'b0)
            $fatal(1, "ERROR en salidas IDLE");

        c10 = 1;
        step();
        clear_inputs();

        c10 = 1;
        step();
        clear_inputs();

        if (ready !== 1'b1 || idle !== 1'b0)
            $fatal(1, "ERROR en salidas LISTO");

        sel = 1;
        step();
        clear_inputs();

        if (dispense !== 1'b1 || ready !== 1'b0)
            $fatal(1, "ERROR en salidas DISPENSAR");

        done = 1;
        step();
        clear_inputs();

        $display("");
        $display("================================");
        $display(" TODAS LAS PRUEBAS FINALIZARON");
        $display("================================");

        $finish;
    end

endmodule
