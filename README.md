# traffic_light_sim

Simulasi pengendali lampu lalu lintas 2 arah (Jalan A dan Jalan B) dengan tombol penyeberang, ditulis dalam SystemVerilog.

## Struktur

`src/` berisi RTL: `traffic_light_core.sv`, `tl_tick_gen.sv`, `tl_debounce.sv`.

`tb/` berisi testbench, golden model Python, dan vektor uji di `tb/vectors/`.

`run_modelsim.do` adalah skrip kompilasi, simulasi, dan waveform.

`librelane/` berisi implementasi ASIC (RTL → GDS) dengan LibreLane + PDK sky130, hasil layout GDS (`traffic_light_core` dan subsistem `tl_debounce`), serta skrip dan panduan membuka layout di KLayout. Lihat [librelane/README.md](librelane/README.md).

## Cara menjalankan

Opsional, untuk membuat ulang vektor uji: `python tb/golden_model.py`

Di ModelSim, pindah ke folder proyek lalu jalankan: `do run_modelsim.do`
