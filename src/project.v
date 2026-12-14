// Tiny Tapeout wrapper untuk vending machine Farid (Ayubi77-ops)
// Top module: tt_um_ayubi77ops_vending_machine
// Username GitHub "Ayubi77-ops" ditulis tanpa strip karena nama modul
// Verilog tidak boleh mengandung '-'.
//
// File yang dipakai dari versi FPGA (disalin apa adanya ke src/):
//   - vending_fsm.v
//   - btn_cond.v
// File baru di repo ini:
//   - project.v (file ini, wrapper tt_um_)
//   - vm_timer.v (pengganti vm_timer.v FPGA yang tidak ikut ter-upload;
//     lihat docs/FPGA_ASIC_NOTES.md)
// File FPGA yang TIDAK dibawa ke Tiny Tapeout:
//   - lcd_ctrl.v, seg7.v, vending_top.v, vending_pins.qsf, tb_vending.v
//
// Pin mapping (sama dengan info.yaml dan docs/info.md):
//   ui_in[0]    : koin 5k  (aktif HIGH, tahan > DEB_CYC clock)
//   ui_in[1]    : koin 10k (aktif HIGH)
//   ui_in[2]    : beli    (aktif HIGH)
//   ui_in[4:3]  : drink_sel, 00/01 = harga 10, 10/11 = harga 15
//   ui_in[7:5]  : tidak dipakai
//   uo_out[3:0] : drink_led (one-hot, aktif saat dispense)
//   uo_out[4]   : err_led (saldo kurang)
//   uo_out[5]   : max_led (saldo 20)
//   uo_out[7:6] : kembalian: 00=0, 01=5, 10=10
//   uio_out[4:0]: saldo biner (0..20)
//   uio_out[7:5]: 0
//   uio_oe      : 8'b00011111 (hanya uio[4:0] yang output)
//
// Parameter waktu di bawah ini DIPILIH UNTUK TEST COCOTB.
// Clock test di test/test.py adalah 100 kHz (periode 10 us), jadi
// T_DISP=10000 sama dengan 100 ms simulasi dan T_ERR=5000 sama dengan
// 50 ms simulasi. Di clock hardware 50 MHz (CLOCK_PERIOD 20 ns di
// src/config.json), T_DISP yang sama hanya 200 us, jadi LED dispense
// hanya menyala singkat. Untuk demo nyata naikkan T_DISP/T_ERR
// (mis. 1_000_000 / 500_000), dengan konsekuensi test cocotb jadi
// jauh lebih lama. Jangan pakai nilai FPGA 150_000_000 / 75_000_000
// di Tiny Tapeout tanpa penyesuaian.
`default_nettype none
module tt_um_ayubi77ops_vending_machine #(
    parameter DEB_CYC = 20,
    parameter T_DISP  = 10_000,
    parameter T_ERR   = 5_000
)(
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);
    wire _unused = &{uio_in, ui_in[7:5], 1'b0};

    // btn_cond aslinya aktif-LOW (btn_n), jadi dibalik dari ui_in yang aktif-HIGH.
    wire p_5k, p_10k, p_buy;
    btn_cond #(.DEB_CYC(DEB_CYC)) u_b5  (.clk(clk), .rst_n(rst_n), .btn_n(~ui_in[0]), .pulse(p_5k));
    btn_cond #(.DEB_CYC(DEB_CYC)) u_b10 (.clk(clk), .rst_n(rst_n), .btn_n(~ui_in[1]), .pulse(p_10k));
    btn_cond #(.DEB_CYC(DEB_CYC)) u_buy (.clk(clk), .rst_n(rst_n), .btn_n(~ui_in[2]), .pulse(p_buy));

    wire timer_en, timer_done, err_done;
    vm_timer #(.T_DISP(T_DISP), .T_ERR(T_ERR)) u_tmr (
        .clk(clk), .rst_n(rst_n), .en(timer_en),
        .done_disp(timer_done), .done_err(err_done));

    wire [4:0] saldo, kembalian;
    wire [3:0] drink_led;
    wire err_led, max_led;
    vending_fsm u_fsm (
        .clk(clk), .rst_n(rst_n),
        .p_5k(p_5k), .p_10k(p_10k), .p_buy(p_buy),
        .drink_sel(ui_in[4:3]),
        .timer_done(timer_done), .err_done(err_done),
        .timer_en(timer_en),
        .saldo(saldo), .kembalian(kembalian),
        .drink_led(drink_led), .err_led(err_led), .max_led(max_led));

    wire [1:0] change_code = (kembalian == 5'd10) ? 2'd2 :
                             (kembalian == 5'd5)  ? 2'd1 : 2'd0;

    assign uo_out  = ena ? {change_code, max_led, err_led, drink_led} : 8'h00;
    assign uio_out = ena ? {3'b000, saldo} : 8'h00;
    assign uio_oe  = 8'b0001_1111;
endmodule
`default_nettype wire
