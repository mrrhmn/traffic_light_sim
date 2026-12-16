// =====================================================================
// tl_tick_gen
// Pembangkit pulsa "tick" : aktif 1 siklus clock setiap 1 detik.
//
// - tick BUKAN clock baru, melainkan sinyal enable. Semua flip-flop
//   tetap memakai clk yang sama (satu domain clock), sehingga aman
//   untuk analisis timing di FPGA maupun OpenSTA (LibreLane).
// - Lebar counter = ceil(log2(CLK_HZ)); contoh 50 MHz -> 26 bit.
// =====================================================================
module tl_tick_gen #(
    parameter int CLK_HZ = 50_000_000   // jumlah siklus clk dalam 1 detik
) (
    input  logic clk,
    input  logic rst_n,                 // reset aktif-rendah (asinkron)
    output logic tick                   // pulsa 1 siklus tiap CLK_HZ siklus
);
    localparam int            CW   = (CLK_HZ > 1) ? $clog2(CLK_HZ) : 1;
    localparam logic [CW-1:0] LAST = CW'(CLK_HZ - 1);

    logic [CW-1:0] cnt;                 // hitungan 0 .. CLK_HZ-1

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)           cnt <= '0;
        else if (cnt == LAST) cnt <= '0;        // genap 1 detik -> mulai lagi
        else                  cnt <= cnt + 1'b1;
    end

    assign tick = (cnt == LAST);

endmodule
