// =====================================================================
// tl_debounce
// Synchronizer 2 flip-flop + debouncer + deteksi tepi naik
// untuk tombol penyeberang.
//
// - btn_in   : tombol mentah, aktif-tinggi (1 = ditekan).
//              Kalau tombol di board aktif-rendah, dibalik di wrapper.
// - btn_press: pulsa 1 siklus clock satu kali setiap tombol ditekan
//              (sesudah sinyalnya stabil selama DB_CYCLES siklus).
// =====================================================================
module tl_debounce #(
    parameter int DB_CYCLES = 1_000_000 // lama stabil: 20 ms @ 50 MHz
) (
    input  logic clk,
    input  logic rst_n,                 // reset aktif-rendah (asinkron)
    input  logic btn_in,
    output logic btn_press
);
    localparam int            N    = (DB_CYCLES > 1) ? DB_CYCLES : 1;
    localparam int            DW   = (N > 1) ? $clog2(N) : 1;
    localparam logic [DW-1:0] LAST = DW'(N - 1);

    logic          sync1, sync2;        // synchronizer 2 flip-flop
    logic          stable;              // nilai tombol yang sudah stabil
    logic          stable_q;            // stable satu siklus sebelumnya
    logic [DW-1:0] cnt;                 // lama sync2 berbeda dari stable

    // 1) Synchronizer: tombol asinkron diselaraskan ke clk
    //    (mencegah metastabilitas masuk ke logika berikutnya)
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sync1 <= 1'b0;
            sync2 <= 1'b0;
        end else begin
            sync1 <= btn_in;
            sync2 <= sync1;
        end
    end

    // 2) Debounce: stable baru ikut berubah kalau sync2 berbeda
    //    terus-menerus selama N siklus (pantulan tombol diabaikan)
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            stable <= 1'b0;
            cnt    <= '0;
        end else if (sync2 == stable) begin
            cnt    <= '0;               // tidak ada perubahan
        end else if (cnt == LAST) begin
            stable <= sync2;            // sudah stabil N siklus -> terima
            cnt    <= '0;
        end else begin
            cnt    <= cnt + 1'b1;
        end
    end

    // 3) Deteksi tepi naik: pulsa saat stable berubah 0 -> 1
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) stable_q <= 1'b0;
        else        stable_q <= stable;
    end

    assign btn_press = stable & ~stable_q;

endmodule
