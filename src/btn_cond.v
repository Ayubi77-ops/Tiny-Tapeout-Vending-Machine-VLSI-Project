// Sinkronisasi + debouncer + edge detector untuk push button DE2-115 (aktif LOW)
// Output: pulse 1 clock saat tombol selesai ditekan (stabil selama DEB_CYC clock)
module btn_cond #(
    parameter DEB_CYC = 1_000_000          // 20 ms @ 50 MHz
)(
    input  wire clk,
    input  wire rst_n,
    input  wire btn_n,                     // KEY[x], 0 = ditekan
    output wire pulse
);
    reg s0, s1;                            // 2-FF synchronizer
    reg stable, stable_d;
    reg [23:0] cnt;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            s0 <= 1'b0; s1 <= 1'b0;
            stable <= 1'b0; stable_d <= 1'b0;
            cnt <= 24'd0;
        end else begin
            s0 <= ~btn_n;                  // dibalik -> aktif HIGH
            s1 <= s0;
            stable_d <= stable;
            if (s1 != stable) begin
                if (cnt == DEB_CYC - 1) begin
                    stable <= s1;
                    cnt    <= 24'd0;
                end else
                    cnt <= cnt + 24'd1;
            end else
                cnt <= 24'd0;
        end
    end

    assign pulse = stable & ~stable_d;     // rising edge detector
endmodule
