// =====================================================================
// traffic_light_core
// Pengendali lampu lalu lintas perempatan 2 arah (Jalan A dan Jalan B)
// dengan tombol penyeberang jalan.
//
// Portabel: tanpa PLL, tanpa pin mapping, tanpa primitive vendor.
// Core yang sama dipakai untuk FPGA (lewat wrapper) dan LibreLane.
//
// Hierarki:
//   traffic_light_core
//     |-- tl_tick_gen : pulsa tick 1 kali per detik (datapath)
//     |-- tl_debounce : synchronizer + debouncer tombol (datapath)
//     |-- FSM 7 state : control path (di modul ini)
//
// Aturan tombol:
//   - Lampu kendaraan tidak langsung merah: hijau -> kuning -> merah.
//   - Tombol baru dilayani setelah hijau menyala minimal T_MIN detik.
//   - Tekanan disimpan di ped_req sampai PED_FLASH selesai;
//     ditekan berkali-kali tetap dihitung satu permintaan.
// =====================================================================
module traffic_light_core #(
    parameter int CLK_HZ    = 50_000_000,   // siklus clk per 1 detik
    parameter int DB_CYCLES = CLK_HZ / 50,  // debounce 20 ms

    // Durasi tiap fase, dalam detik (tick). Semua harus >= 1.
    parameter int T_GREEN   = 10,           // hijau normal
    parameter int T_MIN     = 5,            // hijau minimum sebelum tombol dilayani
    parameter int T_YELLOW  = 3,            // kuning
    parameter int T_ALLRED  = 1,            // semua merah (jeda pengaman)
    parameter int T_WALK    = 7,            // pejalan hijau
    parameter int T_FLASH   = 3             // pejalan hijau berkedip
) (
    input  logic clk,
    input  logic rst_n,                     // reset aktif-rendah (asinkron)
    input  logic ped_btn,                   // tombol penyeberang, aktif-tinggi

    output logic a_red, a_yellow, a_green,  // lampu Jalan A
    output logic b_red, b_yellow, b_green,  // lampu Jalan B
    output logic ped_red, ped_green         // lampu pejalan kaki
);
    // -----------------------------------------------------------------
    // Lebar timer fase: cukup untuk durasi terpanjang
    // -----------------------------------------------------------------
    localparam int M1    = (T_GREEN  > T_YELLOW) ? T_GREEN  : T_YELLOW;
    localparam int M2    = (T_ALLRED > T_WALK)   ? T_ALLRED : T_WALK;
    localparam int M3    = (M1 > M2)             ? M1       : M2;
    localparam int T_MAX = (M3 > T_FLASH)        ? M3       : T_FLASH;
    localparam int TW    = (T_MAX > 1) ? $clog2(T_MAX) : 1;

    // Nilai timer pada detik terakhir tiap fase (timer mulai dari 0)
    localparam logic [TW-1:0] GREEN_END  = TW'(T_GREEN  - 1);
    localparam logic [TW-1:0] MIN_END    = TW'(T_MIN    - 1);
    localparam logic [TW-1:0] YELLOW_END = TW'(T_YELLOW - 1);
    localparam logic [TW-1:0] ALLRED_END = TW'(T_ALLRED - 1);
    localparam logic [TW-1:0] WALK_END   = TW'(T_WALK   - 1);
    localparam logic [TW-1:0] FLASH_END  = TW'(T_FLASH  - 1);

    // -----------------------------------------------------------------
    // State FSM (enum)
    // -----------------------------------------------------------------
    typedef enum logic [2:0] {
        S_A_GREEN   = 3'd0, // A hijau,  B merah,  pejalan merah
        S_A_YELLOW  = 3'd1, // A kuning, B merah,  pejalan merah
        S_B_GREEN   = 3'd2, // A merah,  B hijau,  pejalan merah
        S_B_YELLOW  = 3'd3, // A merah,  B kuning, pejalan merah
        S_ALL_RED   = 3'd4, // semua kendaraan merah, pejalan merah
        S_PED_WALK  = 3'd5, // semua kendaraan merah, pejalan hijau
        S_PED_FLASH = 3'd6  // semua kendaraan merah, pejalan hijau berkedip
    } state_t;

    state_t        state, state_next;
    logic          phase_done;      // fase sekarang selesai pada tick ini
    logic [TW-1:0] timer;           // detik yang sudah lewat di fase ini
    logic          tick;            // pulsa 1 kali per detik
    logic          btn_press;       // pulsa tombol (sudah di-debounce)
    logic          ped_req;         // ada permintaan menyeberang
    logic          next_b;          // 1 = setelah fase pejalan, giliran B hijau
    logic          blink_on;        // nyala kedip lampu pejalan

    // -----------------------------------------------------------------
    // Datapath: tick 1 detik dan pengolah tombol
    // -----------------------------------------------------------------
    tl_tick_gen #(
        .CLK_HZ (CLK_HZ)
    ) u_tick (
        .clk    (clk),
        .rst_n  (rst_n),
        .tick   (tick)
    );

    tl_debounce #(
        .DB_CYCLES (DB_CYCLES)
    ) u_btn (
        .clk       (clk),
        .rst_n     (rst_n),
        .btn_in    (ped_btn),
        .btn_press (btn_press)
    );

    // -----------------------------------------------------------------
    // Control path: logika state berikutnya
    // -----------------------------------------------------------------
    always_comb begin
        phase_done = 1'b0;
        state_next = state;

        case (state)
            S_A_GREEN:
                if (timer == GREEN_END || (ped_req && timer >= MIN_END)) begin
                    phase_done = 1'b1;
                    state_next = S_A_YELLOW;
                end

            S_A_YELLOW:
                if (timer == YELLOW_END) begin
                    phase_done = 1'b1;
                    if (ped_req) state_next = S_ALL_RED;
                    else         state_next = S_B_GREEN;
                end

            S_B_GREEN:
                if (timer == GREEN_END || (ped_req && timer >= MIN_END)) begin
                    phase_done = 1'b1;
                    state_next = S_B_YELLOW;
                end

            S_B_YELLOW:
                if (timer == YELLOW_END) begin
                    phase_done = 1'b1;
                    if (ped_req) state_next = S_ALL_RED;
                    else         state_next = S_A_GREEN;
                end

            S_ALL_RED:
                if (timer == ALLRED_END) begin
                    phase_done = 1'b1;
                    state_next = S_PED_WALK;
                end

            S_PED_WALK:
                if (timer == WALK_END) begin
                    phase_done = 1'b1;
                    state_next = S_PED_FLASH;
                end

            S_PED_FLASH:
                if (timer == FLASH_END) begin
                    phase_done = 1'b1;
                    if (next_b) state_next = S_B_GREEN;
                    else        state_next = S_A_GREEN;
                end

            default: begin              // kode state tidak sah -> pulih
                phase_done = 1'b1;
                state_next = S_A_GREEN;
            end
        endcase
    end

    // -----------------------------------------------------------------
    // Register state dan timer fase (hanya bergerak saat tick)
    // -----------------------------------------------------------------
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= S_A_GREEN;
            timer <= '0;
        end else if (tick) begin
            if (phase_done) begin
                state <= state_next;    // pindah fase, timer mulai dari 0
                timer <= '0;
            end else begin
                timer <= timer + 1'b1;
            end
        end
    end

    // -----------------------------------------------------------------
    // Register permintaan menyeberang dan arah berikutnya
    // -----------------------------------------------------------------
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            ped_req <= 1'b0;
            next_b  <= 1'b0;
        end else begin
            // Dicatat saat masuk ALL_RED: setelah fase pejalan, hijau
            // diberikan ke jalan yang belum dapat giliran
            if (tick && phase_done && state_next == S_ALL_RED)
                next_b <= (state == S_A_YELLOW);

            // Di-clear saat PED_FLASH selesai; selain itu di-set tombol
            if (tick && phase_done && state == S_PED_FLASH)
                ped_req <= 1'b0;
            else if (btn_press)
                ped_req <= 1'b1;
        end
    end

    // -----------------------------------------------------------------
    // Output lampu: hanya ditentukan state (Moore)
    // -----------------------------------------------------------------
    // Kedip: menyala saat timer genap (detik ke-0, 2, ...)
    assign blink_on = ~timer[0];

    always_comb begin
        {a_red, a_yellow, a_green} = 3'b000;
        {b_red, b_yellow, b_green} = 3'b000;
        {ped_red, ped_green}       = 2'b00;

        case (state)
            S_A_GREEN:   begin a_green  = 1'b1; b_red    = 1'b1; ped_red   = 1'b1; end
            S_A_YELLOW:  begin a_yellow = 1'b1; b_red    = 1'b1; ped_red   = 1'b1; end
            S_B_GREEN:   begin a_red    = 1'b1; b_green  = 1'b1; ped_red   = 1'b1; end
            S_B_YELLOW:  begin a_red    = 1'b1; b_yellow = 1'b1; ped_red   = 1'b1; end
            S_ALL_RED:   begin a_red    = 1'b1; b_red    = 1'b1; ped_red   = 1'b1; end
            S_PED_WALK:  begin a_red    = 1'b1; b_red    = 1'b1; ped_green = 1'b1; end
            S_PED_FLASH: begin a_red    = 1'b1; b_red    = 1'b1; ped_green = blink_on; end
            default:     begin a_red    = 1'b1; b_red    = 1'b1; ped_red   = 1'b1; end
        endcase
    end

endmodule
