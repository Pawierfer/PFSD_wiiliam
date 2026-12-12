// =====================================================================
//  MAQUINA EXPENDEDORA DE BEBIDAS - FSM ESTRUCTURAL (a compuertas)
//  Tang Primer 25K Dock (Sipeed) - Gowin GW5A-LV25MG121
// =====================================================================
//
//  IDEA GENERAL
//  ------------
//  La maquina acumula credito con monedas de "5" y "10". Cuando el
//  credito llega a 20 o mas, el usuario puede confirmar la compra
//  (sel) y la maquina entra en estado de ENTREGA. En cualquier
//  momento (antes de comprar) se puede CANCELAR y la maquina entra
//  en estado de DEVOLUCION DE CAMBIO. Ambos estados finales duran
//  un tiempo fijo (dado por un temporizador) y luego la maquina
//  regresa sola al estado inicial.
//
//  7 ESTADOS (Moore, codificados en 3 bits Q2 Q1 Q0):
//
//   Estado          Codigo   Significado
//   S0  IDLE         000     Sin credito, esperando moneda
//   S1  CREDITO_5     001     Hay 5 de credito
//   S2  CREDITO_10    010     Hay 10 de credito
//   S3  CREDITO_15    011     Hay 15 de credito
//   S4  LISTO         100     Credito >= 20, se puede comprar
//   S5  ENTREGANDO    101     Dispensando la bebida
//   S6  DEVOLVIENDO   110     Devolviendo cambio (cancelado)
//
//  4 ENTRADAS:  c5, c10 (monedas), sel (confirmar), can (cancelar)
//  4 SALIDAS:   idle, ready, dispense, change  (+ display 7 seg. opcional)
//
//  TABLA DE TRANSICION (se asume que el usuario presiona UN boton a
//  la vez; por eso no hace falta logica de prioridad entre botones,
//  solo "cancelar" se revisa primero dentro de cada estado):
//
//   Estado actual | Entrada activa | Estado siguiente
//   --------------|-----------------|------------------
//   S0            | c5              | S1
//   S0            | c10             | S2
//   S0            | (nada)          | S0
//   S1            | can             | S6
//   S1            | c5              | S2
//   S1            | c10             | S3
//   S1            | (nada)          | S1
//   S2            | can             | S6
//   S2            | c5              | S3
//   S2            | c10             | S4
//   S2            | (nada)          | S2
//   S3            | can             | S6
//   S3            | c5  o c10       | S4
//   S3            | (nada)          | S3
//   S4            | can             | S6
//   S4            | sel             | S5
//   S4            | (nada)          | S4
//   S5            | done            | S0
//   S5            | ~done           | S5
//   S6            | done            | S0
//   S6            | ~done           | S6
//
//  A partir de esta tabla se sacan las ecuaciones de suma de
//  productos (SOP) para D2, D1, D0 (proximo estado). Cada termino
//  de esas ecuaciones se implementa abajo con UNA compuerta AND, y
//  cada ecuacion completa con UNA compuerta OR. Asi se puede mostrar
//  al profesor: tabla -> ecuacion -> compuerta, sin cajas negras.
// =====================================================================


// ---------------------------------------------------------------------
//  fsm_core: el corazon de la maquina de estados, 100% estructural
//  (unicamente compuertas and / or / not; el unico elemento con
//  "memoria" son los 3 flip-flop tipo D del registro de estado,
//  que es el bloque de almacenamiento estandar en cualquier FSM
//  sincrona -- la logica de PROXIMO ESTADO y de SALIDAS es toda
//  combinacional, hecha con compuertas).
// ---------------------------------------------------------------------
module fsm_core (
    input  wire clk,
    input  wire rst,     // reset sincrono, activo en alto
    input  wire c5,      // pulso: moneda de 5
    input  wire c10,     // pulso: moneda de 10
    input  wire sel,     // pulso: confirmar compra
    input  wire can,     // pulso: cancelar
    input  wire done,    // fin del temporizador (entrega/cambio listos)
    output wire Q2, Q1, Q0,     // estado actual (para depurar / display)
    output wire idle,           // S0
    output wire ready,          // S4
    output wire dispense,       // S5
    output wire change          // S6
);

    // ---- señales negadas (compuertas NOT) ----
    wire nQ2, nQ1, nQ0, nc5, nc10, nsel, ncan, ndone;
    not (nQ2,  Q2);
    not (nQ1,  Q1);
    not (nQ0,  Q0);
    not (nc5,  c5);
    not (nc10, c10);
    not (nsel, sel);
    not (ncan, can);
    not (ndone, done);

    // ---- decodificador de estado actual: 1 compuerta AND (3 entradas)
    //      por cada uno de los 7 estados ----
    wire m0, m1, m2, m3, m4, m5, m6;
    and (m0, nQ2, nQ1, nQ0);   // detecta estado 000 = S0
    and (m1, nQ2, nQ1,  Q0);   // detecta estado 001 = S1
    and (m2, nQ2,  Q1, nQ0);   // detecta estado 010 = S2
    and (m3, nQ2,  Q1,  Q0);   // detecta estado 011 = S3
    and (m4,  Q2, nQ1, nQ0);   // detecta estado 100 = S4
    and (m5,  Q2, nQ1,  Q0);   // detecta estado 101 = S5
    and (m6,  Q2,  Q1, nQ0);   // detecta estado 110 = S6

    // ---- salidas Moore: dependen solo del estado -> una sola
    //      compuerta buffer que "copia" el bit del decodificador ----
    buf (idle,     m0);
    buf (ready,    m4);
    buf (dispense, m5);
    buf (change,   m6);

    // =================================================================
    //  D0 = bit menos significativo del proximo estado
    //  (vale 1 cuando el destino es S1=001, S3=011 o S5=101)
    // =================================================================
    wire t0a, t0b, t0c, t0d, t0e, t0f, t0g;
    and (t0a, m0, c5);                  // S0 --c5--> S1
    and (t0b, m1, c10);                 // S1 --c10-> S3
    and (t0c, m2, c5);                  // S2 --c5--> S3
    and (t0d, m4, sel);                 // S4 --sel-> S5
    and (t0e, m1, ncan, nc5, nc10);     // S1 se mantiene
    and (t0f, m3, ncan, nc5, nc10);     // S3 se mantiene
    and (t0g, m5, ndone);               // S5 se mantiene
    wire D0;
    or  (D0, t0a, t0b, t0c, t0d, t0e, t0f, t0g);

    // =================================================================
    //  D1 = bit medio del proximo estado
    //  (vale 1 cuando el destino es S2=010, S3=011 o S6=110)
    // =================================================================
    wire t1a, t1b, t1c, t1d, t1e, t1f, t1g, t1h, t1i, t1j, t1k;
    and (t1a, m0, c10);                 // S0 --c10-> S2
    and (t1b, m1, c5);                  // S1 --c5--> S2
    and (t1c, m1, c10);                 // S1 --c10-> S3
    and (t1d, m1, can);                 // S1 --can-> S6
    and (t1e, m2, c5);                  // S2 --c5--> S3
    and (t1f, m2, can);                 // S2 --can-> S6
    and (t1g, m3, can);                 // S3 --can-> S6
    and (t1h, m4, can);                 // S4 --can-> S6
    and (t1i, m2, ncan, nc5, nc10);     // S2 se mantiene
    and (t1j, m3, ncan, nc5, nc10);     // S3 se mantiene
    and (t1k, m6, ndone);               // S6 se mantiene
    wire D1;
    or  (D1, t1a, t1b, t1c, t1d, t1e, t1f, t1g, t1h, t1i, t1j, t1k);

    // =================================================================
    //  D2 = bit mas significativo del proximo estado
    //  (vale 1 cuando el destino es S4=100, S5=101 o S6=110)
    // =================================================================
    wire t2a, t2b, t2c, t2d, t2e, t2f, t2g, t2h, t2i, t2j, t2k;
    and (t2a, m2, c10);                 // S2 --c10-> S4
    and (t2b, m3, c5);                  // S3 --c5--> S4
    and (t2c, m3, c10);                 // S3 --c10-> S4
    and (t2d, m1, can);                 // S1 --can-> S6
    and (t2e, m2, can);                 // S2 --can-> S6
    and (t2f, m3, can);                 // S3 --can-> S6
    and (t2g, m4, can);                 // S4 --can-> S6
    and (t2h, m4, sel);                 // S4 --sel-> S5
    and (t2i, m4, ncan, nsel);          // S4 se mantiene
    and (t2j, m5, ndone);               // S5 se mantiene
    and (t2k, m6, ndone);               // S6 se mantiene
    wire D2;
    or  (D2, t2a, t2b, t2c, t2d, t2e, t2f, t2g, t2h, t2i, t2j, t2k);

    // ---- registro de estado: 3 flip-flops tipo D con reset sincrono.
    //      Esta es la UNICA parte con memoria; todo lo de arriba es
    //      logica combinacional pura hecha con compuertas. ----
    reg r2, r1, r0;
    always @(posedge clk) begin
        if (rst) begin
            r2 <= 1'b0;
            r1 <= 1'b0;
            r0 <= 1'b0;
        end else begin
            r2 <= D2;
            r1 <= D1;
            r0 <= D0;
        end
    end

    assign Q2 = r2;
    assign Q1 = r1;
    assign Q0 = r0;

endmodule


// ---------------------------------------------------------------------
//  edge_detect: convierte un boton "sostenido" en un pulso de UN solo
//  ciclo de reloj (flanco de subida). Circuito de apoyo, no forma
//  parte de la logica de estados en si.
// ---------------------------------------------------------------------
module edge_detect (
    input  wire clk,
    input  wire rst,
    input  wire level,
    output wire pulse
);
    reg q1, q2;
    always @(posedge clk) begin
        if (rst) begin
            q1 <= 1'b0;
            q2 <= 1'b0;
        end else begin
            q1 <= level;
            q2 <= q1;
        end
    end
    assign pulse = q1 & ~q2;
endmodule


// ---------------------------------------------------------------------
//  timer_hold: cuenta ciclos de reloj mientras "hold"=1 (o sea,
//  mientras la FSM esta en S5 o S6). Cuando llega al tope genera
//  "done" por un ciclo, lo que le indica a la FSM que ya puede volver
//  a IDLE. Sirve para que S5/S6 duren un tiempo visible (ej. ~1s) en
//  vez de un solo ciclo de reloj (invisible al ojo humano).
// ---------------------------------------------------------------------
module timer_hold #(
    parameter WIDTH    = 25,
    parameter MAXCOUNT = 24_000_000   // ajustar segun frecuencia real del reloj
) (
    input  wire clk,
    input  wire hold,
    output reg  done
);
    reg [WIDTH-1:0] cnt;
    always @(posedge clk) begin
        if (!hold) begin
            cnt  <= 0;
            done <= 1'b0;
        end else if (cnt == MAXCOUNT - 1) begin
            cnt  <= 0;
            done <= 1'b1;
        end else begin
            cnt  <= cnt + 1'b1;
            done <= 1'b0;
        end
    end
endmodule


// ---------------------------------------------------------------------
//  seg7_decoder: muestra en un display de 7 segmentos el numero del
//  estado actual (0 a 6), para que en la demo se vea claramente en
//  cual de los 7 estados esta la maquina. Salida LOGICA (1 = segmento
//  encendido), orden seg = {g,f,e,d,c,b,a}. La inversion fisica para
//  displays de anodo comun se hace en vending_top, no aqui, para que
//  este modulo se pueda reutilizar con cualquier tipo de display.
// ---------------------------------------------------------------------
module seg7_decoder (
    input  wire [2:0] state,
    output reg  [6:0] seg   // {g,f,e,d,c,b,a}
);
    always @(*) begin
        case (state)
            3'd0: seg = 7'b0111111; // "0"
            3'd1: seg = 7'b0000110; // "1"
            3'd2: seg = 7'b1011011; // "2"
            3'd3: seg = 7'b1001111; // "3"
            3'd4: seg = 7'b1100110; // "4"
            3'd5: seg = 7'b1101101; // "5"
            3'd6: seg = 7'b1111101; // "6"
            default: seg = 7'b0000000;
        endcase
    end
endmodule


// ---------------------------------------------------------------------
//  vending_top: modulo de nivel superior, conecta botones fisicos,
//  LEDs y display de la Tang Primer 25K Dock con el nucleo fsm_core.
// ---------------------------------------------------------------------
module vending_top (
    input  wire clk,        // reloj del sistema
    input  wire rst_n,      // boton de reset fisico, activo en bajo
    input  wire btn_c5,     // boton moneda de 5
    input  wire btn_c10,    // boton moneda de 10
    input  wire btn_sel,    // boton seleccionar / confirmar compra
    input  wire btn_can,    // boton cancelar
    output wire led_idle,
    output wire led_ready,
    output wire led_dispense,
    output wire led_change,
    output wire [6:0] seg   // display de 7 segmentos {g,f,e,d,c,b,a}
);

    wire rst;
    not (rst, rst_n);   // rst_n activo en bajo -> rst activo en alto

    // --- pulsos de un ciclo por cada boton (anti-rebote simple) ---
    wire p_c5, p_c10, p_sel, p_can;
    edge_detect ED_C5  (.clk(clk), .rst(rst), .level(btn_c5),  .pulse(p_c5));
    edge_detect ED_C10 (.clk(clk), .rst(rst), .level(btn_c10), .pulse(p_c10));
    edge_detect ED_SEL (.clk(clk), .rst(rst), .level(btn_sel), .pulse(p_sel));
    edge_detect ED_CAN (.clk(clk), .rst(rst), .level(btn_can), .pulse(p_can));

    // --- nucleo de la FSM (estructural, ver arriba) ---
    wire [2:0] state;
    wire idle_w, ready_w, dispense_w, change_w, done_w, hold_w;

    or (hold_w, dispense_w, change_w);

    fsm_core FSM (
        .clk(clk), .rst(rst),
        .c5(p_c5), .c10(p_c10), .sel(p_sel), .can(p_can),
        .done(done_w),
        .Q2(state[2]), .Q1(state[1]), .Q0(state[0]),
        .idle(idle_w), .ready(ready_w), .dispense(dispense_w), .change(change_w)
    );

    // --- temporizador que sostiene S5/S6 un tiempo visible ---
    timer_hold #(.WIDTH(25), .MAXCOUNT(24_000_000)) TMR (
        .clk(clk), .hold(hold_w), .done(done_w)
    );

    // --- decodificador de 7 segmentos (muestra el numero de estado) ---
    // seg_logic usa la convencion "1 = segmento encendido" (mas facil
    // de leer y de explicar). Como el display es de ANODO COMUN, el
    // segmento en realidad enciende con un "0" fisico, asi que se
    // invierte cada bit con una compuerta NOT justo antes del pin.
    wire [6:0] seg_logic;
    seg7_decoder SEG (.state(state), .seg(seg_logic));

    not (seg[0], seg_logic[0]);
    not (seg[1], seg_logic[1]);
    not (seg[2], seg_logic[2]);
    not (seg[3], seg_logic[3]);
    not (seg[4], seg_logic[4]);
    not (seg[5], seg_logic[5]);
    not (seg[6], seg_logic[6]);

    assign led_idle     = idle_w;
    assign led_ready     = ready_w;
    assign led_dispense = dispense_w;
    assign led_change   = change_w;

endmodule
