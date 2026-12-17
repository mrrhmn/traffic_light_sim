# ASIC (RTL → GDS) dengan LibreLane + KLayout

Folder ini berisi implementasi fisik (ASIC) desain lampu lalu lintas memakai
**LibreLane 3.0.17** dan PDK **SkyWater sky130A** (`sky130_fd_sc_hd`),
serta file untuk melihat layout-nya di **KLayout**.

## Desain yang dibuat

| Desain | Top module | Die | Flip-flop | DRC | LVS | Setup / Hold slack @ 50 MHz |
|---|---|---|---|---|---|---|
| Chip lengkap | `traffic_light_core` | 200 × 200 µm | 66 | 0 | 0 | +10,53 ns / +0,11 ns |
| Subsistem debouncer | `tl_debounce` | 100 × 100 µm | 24 | 0 | 0 | +12,87 ns / +0,10 ns |

![Layout traffic_light_core](layout_traffic_light_core.png)

![Layout tl_debounce](tl_debounce/layout_tl_debounce.png)

## Isi folder

```
librelane/
├── config.json                  # config LibreLane: traffic_light_core (chip lengkap)
├── run_librelane.ps1            # jalankan flow RTL -> GDS lewat Docker
├── open_klayout.ps1             # buka GDS di KLayout (lewat Docker + WSLg)
├── render_gds.py                # render GDS -> PNG (skrip KLayout)
├── sky130A.lyp                  # warna layer sky130 untuk KLayout
├── PANDUAN_KLAYOUT.md           # panduan pemula membuka & membaca layout
├── layout_traffic_light_core.png
├── run1.log                     # log flow chip lengkap
├── runs/run1/final/             # hasil akhir chip lengkap (GDS, DEF, LEF, netlist, SDF, SPEF, metrics)
└── tl_debounce/
    ├── config.json              # config LibreLane: subsistem tl_debounce
    ├── layout_tl_debounce.png
    ├── run1.log
    └── runs/run1/final/         # hasil akhir tl_debounce
```

File GDS utama:
- `runs/run1/final/gds/traffic_light_core.gds`
- `tl_debounce/runs/run1/final/gds/tl_debounce.gds`

Ringkasan angka lengkap ada di `runs/run1/final/metrics.csv` (dan versi `.json`).

## Cara menjalankan (Windows + Docker Desktop)

Dari folder root repo, di **PowerShell** (bukan terminal Ubuntu):

```powershell
# flow RTL -> GDS
powershell -ExecutionPolicy Bypass -File .\librelane\run_librelane.ps1 --run-tag run2
powershell -ExecutionPolicy Bypass -File .\librelane\run_librelane.ps1 -Design tl_debounce --run-tag run2

# lihat layout di KLayout
powershell -ExecutionPolicy Bypass -File .\librelane\open_klayout.ps1
powershell -ExecutionPolicy Bypass -File .\librelane\open_klayout.ps1 -Design tl_debounce
```

Run pertama mengunduh image Docker `ghcr.io/librelane/librelane:3.0.17` dan
PDK sky130 (otomatis). Penjelasan langkah demi langkah ada di
[PANDUAN_KLAYOUT.md](PANDUAN_KLAYOUT.md).

> Hanya folder `final/` tiap run yang disimpan di repo. File sementara flow
> (`runs/*/tmp`, hasil tiap step) diabaikan lewat `.gitignore` karena besar
> dan bisa dibuat ulang.
