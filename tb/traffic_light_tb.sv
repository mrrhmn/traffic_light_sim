`timescale 1ns/1ps
// =====================================================================
// traffic_light_tb
// Self-checking testbench untuk traffic_light_core.
//
// - Membaca vektor dari golden model (tb/vectors/*.mem).
// - Tiap tick: memberi stimulus tombol/reset, menunggu tick, lalu
//   membandingkan {state, 8 lampu} DUT dengan hasil golden model.
// - Mencetak PASS/FAIL per skenario, cakupan state, dan cakupan
//   transisi FSM. Gelombang disimpan di tb/traffic_light_tb.vcd.
//
// Cara menjalankan (ModelSim):
//   1. python tb/golden_model.py
//   2. Di ModelSim Transcript: do run_modelsim.do
// =====================================================================
module traffic_light_tb;

    // -----------------------------------------------------------------
    // Parameter simulasi
    // Waktu fase (detik) HARUS sama dengan golden_model.py.
    // CLK_HZ dibuat kecil supaya 1 detik = 20 siklus saja.
    // -----------------------------------------------------------------
    localparam int CLK_HZ    = 20;
    localparam int DB_CYCLES = 3;
    localparam int T_GREEN   = 10;
    localparam int T_MIN     = 5;
    localparam int T_YELLOW  = 3;
    localparam int T_ALLRED  = 1;
    localparam int T_WALK    = 7;
    localparam int T_FLASH   = 3;

    localparam int MAXT   = 1024;   // batas jumlah tick vektor
    localparam int N_SCEN = 8;      // skenario 0..7
    localparam int N_ARC  = 10;     // jumlah transisi FSM yang sah

    // Kode stimulus (sama dengan golden_model.py)
    localparam logic [3:0] C_NONE   = 4'd0;
    localparam logic [3:0] C_PRESS  = 4'd1;
    localparam logic [3:0] C_BOUNCE = 4'd2;
    localparam logic [3:0] C_GLITCH = 4'd3;
    localparam logic [3:0] C_RESET  = 4'd4;

    // -----------------------------------------------------------------
    // DUT
    // -----------------------------------------------------------------
    logic clk = 1'b0, rst_n = 1'b0, ped_btn = 1'b0;
    logic a_red, a_yellow, a_green, b_red, b_yellow, b_green, ped_red, ped_green;

    traffic_light_core #(
        .CLK_HZ    (CLK_HZ),
        .DB_CYCLES (DB_CYCLES),
        .T_GREEN   (T_GREEN),
        .T_MIN     (T_MIN),
        .T_YELLOW  (T_YELLOW),
        .T_ALLRED  (T_ALLRED),
        .T_WALK    (T_WALK),
        .T_FLASH   (T_FLASH)
    ) dut (
        .clk       (clk),       .rst_n    (rst_n),    .ped_btn   (ped_btn),
        .a_red     (a_red),     .a_yellow (a_yellow), .a_green   (a_green),
        .b_red     (b_red),     .b_yellow (b_yellow), .b_green   (b_green),
        .ped_red   (ped_red),   .ped_green(ped_green)
    );

    always #5 clk = ~clk;

    // -----------------------------------------------------------------
    // Vektor golden model dan catatan hasil
    // -----------------------------------------------------------------
    logic [15:0] n_ticks_mem [0:0];
    logic [7:0]  stim        [1:MAXT];  // {skenario, kode}
    logic [10:0] exp_vec     [0:MAXT];  // {state, lampu}
    int          n_ticks;

    int    n_cek         [0:N_SCEN-1];
    int    n_salah       [0:N_SCEN-1];
    int    st_hits       [0:6];
    int    arc_hits      [0:N_ARC-1];
    int    arc_dari      [0:N_ARC-1];
    int    arc_ke        [0:N_ARC-1];
    string nama_state    [0:7];
    string nama_skenario [0:N_SCEN-1];

    initial begin
        nama_state[0] = "S_A_GREEN";   nama_state[1] = "S_A_YELLOW";
        nama_state[2] = "S_B_GREEN";   nama_state[3] = "S_B_YELLOW";
        nama_state[4] = "S_ALL_RED";   nama_state[5] = "S_PED_WALK";
        nama_state[6] = "S_PED_FLASH"; nama_state[7] = "(tidak sah)";

        // Sama urutannya dengan SKENARIO di golden_model.py
        nama_skenario[0] = "Kondisi awal setelah reset";
        nama_skenario[1] = "Siklus normal tanpa tombol";
        nama_skenario[2] = "Tombol sebelum T_MIN (A hijau)";
        nama_skenario[3] = "Tombol setelah T_MIN (B hijau)";
        nama_skenario[4] = "Tombol saat lampu kuning";
        nama_skenario[5] = "Tombol ditekan berkali-kali";
        nama_skenario[6] = "Tombol bouncing dan glitch";
        nama_skenario[7] = "Reset di tengah fase pejalan";

        // Transisi FSM yang sah: dari -> ke
        arc_dari[0] = 0; arc_ke[0] = 1; // A_GREEN   -> A_YELLOW
        arc_dari[1] = 1; arc_ke[1] = 2; // A_YELLOW  -> B_GREEN
        arc_dari[2] = 1; arc_ke[2] = 4; // A_YELLOW  -> ALL_RED
        arc_dari[3] = 2; arc_ke[3] = 3; // B_GREEN   -> B_YELLOW
        arc_dari[4] = 3; arc_ke[4] = 0; // B_YELLOW  -> A_GREEN
        arc_dari[5] = 3; arc_ke[5] = 4; // B_YELLOW  -> ALL_RED
        arc_dari[6] = 4; arc_ke[6] = 5; // ALL_RED   -> PED_WALK
        arc_dari[7] = 5; arc_ke[7] = 6; // PED_WALK  -> PED_FLASH
        arc_dari[8] = 6; arc_ke[8] = 0; // PED_FLASH -> A_GREEN
        arc_dari[9] = 6; arc_ke[9] = 2; // PED_FLASH -> B_GREEN
    end

    // -----------------------------------------------------------------
    // Fungsi dan task bantu
    // -----------------------------------------------------------------
    // Output DUT dirangkai sama seperti vektor golden model
    function automatic logic [10:0] vektor_dut();
        logic [2:0] st;
        st = dut.state;
        return {st, a_red, a_yellow, a_green, b_red, b_yellow, b_green,
                ped_red, ped_green};
    endfunction

    // Tambah spasi di kanan supaya kolom laporan rata
    function automatic string rata(input string s, input int lebar);
        string r;
        r = s;
        while (r.len() < lebar) r = {r, " "};
        return r;
    endfunction

    // Bandingkan DUT dengan golden model
    task automatic cek(input int k, input int sc);
        logic [10:0] dapat;
        begin
            dapat = vektor_dut();
            n_cek[sc]++;
            if (dapat !== exp_vec[k]) begin
                n_salah[sc]++;
                $display("  SALAH tick %0d (skenario %0d): harap %s lampu=%b | dapat %s lampu=%b",
                         k, sc, nama_state[exp_vec[k][10:8]], exp_vec[k][7:0],
                         nama_state[dapat[10:8]], dapat[7:0]);
            end
        end
    endtask

    // Mainkan pola tombol, 1 bit per siklus clock (MSB dulu)
    task automatic mainkan(input logic [15:0] pola, input int panjang);
        for (int i = panjang - 1; i >= 0; i--) begin
            @(negedge clk) ped_btn = pola[i];
        end
        @(negedge clk) ped_btn = 1'b0;
    endtask

    // Beri stimulus satu interval tick sesuai kode
    task automatic beri_stimulus(input logic [3:0] kode);
        case (kode)
            C_PRESS:  mainkan(16'b111111, 6);           // tekan 6 siklus
            C_BOUNCE: mainkan(16'b1010111111101000, 16);// memantul, lalu stabil
            C_GLITCH: mainkan(16'b10011000, 8);         // pulsa 1 dan 2 siklus
            C_RESET:  begin                             // reset 2 siklus
                @(negedge clk);
                @(negedge clk) rst_n = 1'b0;
                @(negedge clk);
                @(negedge clk) rst_n = 1'b1;
            end
            default: ;                                  // C_NONE
        endcase
    endtask

    // Tunggu sampai tepi clock yang membawa tick, lalu tunggu
    // register selesai berubah sebelum output dibaca
    task automatic tunggu_tick();
        int jaga;
        begin
            jaga = 0;
            do begin
                @(posedge clk);
                jaga++;
                if (jaga > 3 * CLK_HZ) begin
                    $display("FAIL: tick tidak muncul");
                    $finish;
                end
            end while (dut.tick !== 1'b1);
            #1;
        end
    endtask

    task automatic laporan();
        int    total_salah, ok_state, ok_arc;
        string status;
        begin
            total_salah = 0; ok_state = 1; ok_arc = 1;

            $display("");
            $display("==================== HASIL PER SKENARIO ====================");
            for (int sc = 0; sc < N_SCEN; sc++) begin
                if (n_salah[sc] == 0 && n_cek[sc] > 0) status = "PASS";
                else begin status = "FAIL"; total_salah += (n_salah[sc] > 0) ? n_salah[sc] : 1; end
                $display("  %0d. %s : %s  (%0d cek, %0d salah)", sc,
                         rata(nama_skenario[sc], 32), status, n_cek[sc], n_salah[sc]);
            end

            $display("");
            $display("====================== CAKUPAN STATE =======================");
            for (int s = 0; s < 7; s++) begin
                if (st_hits[s] > 0) status = "OK";
                else begin status = "BELUM"; ok_state = 0; end
                $display("  %s : %s tick  %s", rata(nama_state[s], 12),
                         rata($sformatf("%0d", st_hits[s]), 3), status);
            end

            $display("");
            $display("===================== CAKUPAN TRANSISI =====================");
            for (int a = 0; a < N_ARC; a++) begin
                if (arc_hits[a] > 0) status = "OK";
                else begin status = "BELUM"; ok_arc = 0; end
                $display("  %s -> %s : %0d kali  %s", rata(nama_state[arc_dari[a]], 12),
                         rata(nama_state[arc_ke[a]], 12), arc_hits[a], status);
            end

            $display("");
            if (total_salah == 0 && ok_state && ok_arc)
                $display("HASIL AKHIR: PASS (%0d tick dicek, cakupan state & transisi 100%%)", n_ticks);
            else
                $display("HASIL AKHIR: FAIL");
        end
    endtask

    // -----------------------------------------------------------------
    // Jalannya pengujian
    // -----------------------------------------------------------------
    initial begin : utama
        int         sc, prev, cur;
        logic [3:0] kode;
        bit         ada_reset;

        $dumpfile("tb/traffic_light_tb.vcd");
        $dumpvars(0, traffic_light_tb);

        // 1) Baca vektor golden model
        $readmemh("tb/vectors/n_ticks.mem", n_ticks_mem);
        n_ticks = int'(n_ticks_mem[0]);
        if (n_ticks < 1 || n_ticks > MAXT) begin
            $display("FAIL: n_ticks tidak valid (%0d). Jalankan golden_model.py dulu.", n_ticks);
            $finish;
        end
        $readmemh("tb/vectors/stim.mem",     stim,    1, n_ticks);
        $readmemh("tb/vectors/expected.mem", exp_vec, 0, n_ticks);

        for (int i = 0; i < N_SCEN; i++) begin n_cek[i] = 0; n_salah[i] = 0; end
        for (int i = 0; i < 7; i++)      st_hits[i]  = 0;
        for (int i = 0; i < N_ARC; i++)  arc_hits[i] = 0;

        // 2) Reset awal, lalu cek kondisi awal (vektor indeks 0)
        repeat (3) @(negedge clk);
        rst_n = 1'b1;
        @(negedge clk);
        cek(0, 0);
        prev = int'(dut.state);
        st_hits[prev]++;

        // 3) Satu iterasi = satu tick (1 detik)
        for (int k = 1; k <= n_ticks; k++) begin
            sc        = int'(stim[k][7:4]);
            kode      = stim[k][3:0];
            ada_reset = (kode == C_RESET);

            beri_stimulus(kode);
            tunggu_tick();
            cek(k, sc);

            // Cakupan: perpindahan karena reset tidak dihitung sebagai transisi
            cur = int'(dut.state);
            if (cur < 7) st_hits[cur]++;
            if (!ada_reset && cur != prev)
                for (int a = 0; a < N_ARC; a++)
                    if (arc_dari[a] == prev && arc_ke[a] == cur) arc_hits[a]++;
            prev = cur;
        end

        laporan();
        $finish;
    end

endmodule
