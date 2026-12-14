// FSM Vending Machine - 7 state, encoding biner 3-bit
// Uang: 5 / 10 (satuan ribuan), saldo maks 20, harga 10 atau 15
module vending_fsm (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       p_5k,         // pulsa 1 clock: uang 5 masuk
    input  wire       p_10k,        // pulsa 1 clock: uang 10 masuk
    input  wire       p_buy,        // pulsa 1 clock: tombol beli
    input  wire [1:0] drink_sel,    // 00/01 -> harga 10 ; 10/11 -> harga 15
    input  wire       timer_done,   // 3 detik selesai
    input  wire       err_done,     // 1,5 detik selesai
    output wire       timer_en,     // aktifkan timer
    output wire [4:0] saldo,        // saldo yang ditampilkan (0..20)
    output wire [4:0] kembalian,    // kembalian yang ditampilkan (0,5,10)
    output wire [3:0] drink_led,    // indikator minuman keluar (one-hot)
    output wire       err_led,      // error saldo kurang
    output wire       max_led       // saldo mencapai batas 20
);
    // ---------- Encoding state ----------
    localparam [2:0] S_IDLE     = 3'd0,
                     S_5K       = 3'd1,
                     S_10K      = 3'd2,
                     S_15K      = 3'd3,
                     S_20K      = 3'd4,
                     S_DISPENSE = 3'd5,
                     S_ERR_LOW  = 3'd6;

    reg [2:0] state, next_state;
    reg [2:0] ret_state;            // state tujuan kembali setelah error
    reg [4:0] change_r;             // kembalian yang di-latch
    reg [1:0] drink_r;              // pilihan minuman yang di-latch

    wire [4:0] harga = drink_sel[1] ? 5'd15 : 5'd10;

    // nilai saldo tiap state
    function [4:0] bal;
        input [2:0] s;
        case (s)
            S_5K:    bal = 5'd5;
            S_10K:   bal = 5'd10;
            S_15K:   bal = 5'd15;
            S_20K:   bal = 5'd20;
            default: bal = 5'd0;
        endcase
    endfunction

    // ---------- Next-state logic (kombinasional) ----------
    always @(*) begin
        next_state = state;
        case (state)
            S_IDLE: begin
                if      (p_5k)  next_state = S_5K;
                else if (p_10k) next_state = S_10K;
                else if (p_buy) next_state = S_ERR_LOW;      // 0 < harga
            end
            S_5K: begin
                if      (p_5k)  next_state = S_10K;
                else if (p_10k) next_state = S_15K;
                else if (p_buy) next_state = S_ERR_LOW;      // 5 < 10
            end
            S_10K: begin
                if      (p_5k)  next_state = S_15K;
                else if (p_10k) next_state = S_20K;
                else if (p_buy) next_state = (harga == 5'd10) ? S_DISPENSE : S_ERR_LOW;
            end
            S_15K: begin
                if      (p_5k || p_10k) next_state = S_20K;  // clamp 20
                else if (p_buy)         next_state = S_DISPENSE;
            end
            S_20K: begin
                if (p_buy) next_state = S_DISPENSE;          // p_5k/p_10k: tetap
            end
            S_DISPENSE: if (timer_done) next_state = S_IDLE;
            S_ERR_LOW:  if (err_done)   next_state = ret_state;
            default:    next_state = S_IDLE;
        endcase
    end

    // ---------- Register state & data latch ----------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state     <= S_IDLE;
            ret_state <= S_IDLE;
            change_r  <= 5'd0;
            drink_r   <= 2'b00;
        end else begin
            state <= next_state;

            // simpan state asal sebelum masuk error
            if (next_state == S_ERR_LOW && state != S_ERR_LOW)
                ret_state <= state;

            // hitung & simpan kembalian + minuman saat masuk dispense
            if (next_state == S_DISPENSE && state != S_DISPENSE) begin
                change_r <= bal(state) - harga;
                drink_r  <= drink_sel;
            end

            // transaksi selesai -> reset kembalian
            if (state == S_DISPENSE && next_state == S_IDLE)
                change_r <= 5'd0;
        end
    end

    // ---------- Output ----------
    assign timer_en  = (state == S_DISPENSE) || (state == S_ERR_LOW);
    assign saldo     = (state == S_ERR_LOW) ? bal(ret_state) : bal(state);
    assign kembalian = (state == S_DISPENSE) ? change_r : 5'd0;
    assign drink_led = (state == S_DISPENSE) ? (4'b0001 << drink_r) : 4'b0000;
    assign err_led   = (state == S_ERR_LOW);
    assign max_led   = (state == S_20K);
endmodule
