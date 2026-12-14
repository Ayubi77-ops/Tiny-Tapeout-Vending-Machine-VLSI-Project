// Pengganti vm_timer.v yang hilang dari file yang di-upload.
// Perilaku yang diasumsikan dari pemakaian di vending_top.v / vending_fsm.v:
//   - counter reset saat en=0 atau rst_n=0
//   - done_err  = pulsa 1 clock saat counter mencapai T_ERR
//   - done_disp = pulsa 1 clock saat counter mencapai T_DISP
//   - FSM hanya memakai err_done di state S_ERR_LOW dan timer_done di
//     state S_DISPENSE, jadi kedua done boleh dihasilkan dari counter yang sama.
// KONFIRMASI DULU dengan vm_timer.v asli kamu: kalau timer aslimu
// menahan done=1 (bukan pulsa), atau menghitung dengan cara lain,
// ganti modul ini dengan file aslimu dan sesuaikan parameternya.
`default_nettype none
module vm_timer #(
    parameter T_DISP = 10_000,
    parameter T_ERR  = 5_000
)(
    input  wire clk,
    input  wire rst_n,
    input  wire en,
    output reg  done_disp,
    output reg  done_err
);
    reg [31:0] cnt;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cnt       <= 32'd0;
            done_disp <= 1'b0;
            done_err  <= 1'b0;
        end else if (!en) begin
            cnt       <= 32'd0;
            done_disp <= 1'b0;
            done_err  <= 1'b0;
        end else begin
            cnt       <= cnt + 32'd1;
            done_disp <= (cnt == T_DISP - 1);
            done_err  <= (cnt == T_ERR - 1);
        end
    end
endmodule
`default_nettype wire
