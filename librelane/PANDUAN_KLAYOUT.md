# Panduan Melihat Layout Chip (GDS) dengan KLayout

Panduan ini ditulis untuk yang **belum pernah sama sekali** pakai KLayout.
Ikuti urut dari atas ke bawah.

---

## 0. Kenalan dulu: ini sebenarnya apa?

| Istilah | Artinya (bahasa gampang) |
|---|---|
| **Verilog / SystemVerilog** (`src/*.sv`) | "Resep" rangkaian digital dalam bentuk kode. Ini yang kamu tulis dan simulasikan di ModelSim. |
| **LibreLane** | "Pabrik otomatis" yang mengubah kode Verilog menjadi gambar fisik chip. |
| **GDS** (`.gds`) | **Gambar fisik chip**: bentuk-bentuk persegi di banyak lapisan (layer) yang nanti dicetak di pabrik silikon. Ini hasil akhir flow LibreLane. |
| **KLayout** | Aplikasi untuk **membuka dan melihat** file GDS, mirip "Photoshop-nya" layout chip. |
| **sky130** | Teknologi pabrik (PDK) yang dipakai: proses 130 nm dari SkyWater. |
| **Layer** | Lapisan bahan di chip, misalnya *metal1*, *metal2* (kabel), *poly* (gerbang transistor), *diff* (daerah transistor). Tiap layer punya warna sendiri di KLayout. |
| **Cell / sel standar** | "Balok LEGO" siap pakai: gerbang AND, OR, flip-flop, dll. Chip kamu tersusun dari ribuan sel ini. |
| **File `.lyp`** | File pengaturan warna layer. Tanpa file ini, semua layer tampil dengan warna acak. |

File GDS milikmu ada di:

```
librelane\runs\run1\final\gds\traffic_light_core.gds
```

---

## 1. Membuka KLayout (cara termudah, tanpa instal apa pun)

KLayout sudah ada di dalam image Docker LibreLane yang sudah terunduh, dan
Windows 11 bisa menampilkan jendela aplikasi Linux (fitur **WSLg**).
Skrip `open_klayout.ps1` sudah disiapkan untuk melakukannya.

### Langkah-langkah

1. **Nyalakan Docker Desktop.**
   Cari "Docker Desktop" di menu Start, klik, lalu tunggu sampai ikon paus
   di pojok kanan bawah taskbar berhenti beranimasi (artinya sudah siap).

2. **Buka PowerShell di folder proyek.**
   - Buka File Explorer, masuk ke folder
     `D:\Rahman\Kuliah\S1 TK\Semester 3\APSISDIG\traffic_light_sim`
   - Klik kolom alamat (address bar) di atas, ketik `powershell`, tekan **Enter**.
   - Jendela biru/hitam PowerShell akan muncul, sudah berada di folder proyek.

3. **Jalankan perintah ini** (ketik/paste, lalu Enter):

   ```powershell
   .\librelane\open_klayout.ps1
   ```

   > Kalau muncul error *"running scripts is disabled on this system"*,
   > jalankan dulu perintah ini sekali, lalu ulangi langkah 3:
   >
   > ```powershell
   > Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
   > ```
   > (ketik `Y` lalu Enter bila ditanya)

4. **Tunggu 5–10 detik.** Akan muncul jendela kecil **"Tip"**.
   Klik **OK** / tutup saja. Di belakangnya ada jendela utama KLayout yang
   menampilkan layout chip kamu.

5. **Selesai melihat?** Tutup jendela KLayout seperti biasa (tombol X).
   PowerShell akan kembali normal.

> Catatan: pesan `Fontconfig error ...` di PowerShell itu **normal** dan bisa
> diabaikan. Efeknya hanya huruf di dalam KLayout mungkin terlihat agak beda.

---

## 2. Kenalan dengan tampilan KLayout

```
+--------------------------------------------------------------------+
|  Menu: File  Edit  View  Display  Tools  Macros  Help              |
|  Toolbar: [Select] [Move] [Ruler] ...                              |
+-------------+---------------------------------------+--------------+
|  CELLS      |                                       |  LAYERS      |
|  (daftar    |      AREA GAMBAR (layout chip)        |  (daftar     |
|   cell)     |                                       |   lapisan +  |
|             |                                       |   warnanya)  |
+-------------+---------------------------------------+--------------+
|  Status bar: koordinat posisi mouse (dalam mikrometer, um)         |
+--------------------------------------------------------------------+
```

- **Panel kiri (Cells):** daftar "kotak" penyusun desain. Paling atas adalah
  `traffic_light_core` (chip kamu). Di dalamnya ada sel standar seperti
  `sky130_fd_sc_hd__dfrtp_2` (flip-flop), `sky130_fd_sc_hd__nand2_1`, dll.
- **Tengah:** gambar layout.
- **Panel kanan (Layers):** daftar layer beserta warnanya.

---

## 3. Langkah pertama setelah terbuka (WAJIB)

Saat pertama dibuka, sering yang terlihat hanya **kotak-kotak kosong**
(isinya belum ditampilkan). Lakukan ini:

1. Klik sekali di area gambar (tengah).
2. Tekan tombol **`*`** (bintang, `Shift + 8`)
   → artinya *tampilkan semua tingkat hierarki* (isi semua sel ikut digambar).
   Bisa juga lewat menu **Display → Full Hierarchy**.
3. Tekan **`F2`** → *zoom agar seluruh chip pas di layar*.

Sekarang kamu akan melihat gambar mirip `layout_traffic_light_core.png`:
banyak garis ungu/merah muda (kabel metal), baris-baris sel standar, dan
garis power (VPWR/VGND).

---

## 4. Cara bergerak di dalam layout

| Mau apa | Caranya |
|---|---|
| Zoom in / zoom out | **Putar scroll mouse** |
| Geser tampilan (pan) | **Tahan tombol tengah mouse (scroll) lalu seret**, atau pakai tombol panah keyboard |
| Zoom ke area tertentu | **Tahan klik kanan, seret membentuk kotak** ke kanan-bawah |
| Kembali lihat seluruh chip | **`F2`** |
| Tampilkan isi semua sel | **`*`** |
| Hanya tampilkan kotak luar sel | **`0`** (nol) |

Tips: zoom pelan-pelan ke satu bagian di tengah. Makin dekat, kamu akan
melihat sel standar satu per satu, lalu transistor-transistor di dalamnya.

---

## 5. Bermain dengan layer (lapisan)

Di panel **Layers** (kanan):

- **Double-click** nama layer → layer itu disembunyikan/ditampilkan.
- Contoh latihan:
  1. Sembunyikan semua layer `met2`, `met3`, `met4`, `met5`
     → kabel-kabel atas hilang, sel standar di bawahnya jadi terlihat jelas.
  2. Tampilkan hanya `met1` dan `li1`
     → terlihat kabel-kabel lokal di dalam dan antar sel.
- Klik kanan di panel Layers → **Show All** untuk menampilkan semuanya lagi.

Urutan layer di sky130 dari bawah ke atas (kira-kira):

```
diff / tap  -> daerah transistor (silikon)
poly        -> gerbang transistor
li1         -> local interconnect (kabel paling bawah)
met1        -> metal 1
met2 .. met5 -> metal 2 s.d. 5 (makin atas makin tebal, dipakai untuk power & kabel jauh)
```

> Kalau warna layer terlihat acak/aneh, muat ulang file warna:
> menu **File → Load Layer Properties**, pilih file
> `librelane\sky130A.lyp` (di container terlihat sebagai `/work/librelane/sky130A.lyp`).

---

## 6. Melihat isi satu sel (misalnya flip-flop)

1. Di panel **Cells** (kiri), klik tanda `▸` di samping `traffic_light_core`.
2. Cari sel bernama `sky130_fd_sc_hd__dfrtp_2` (ini flip-flop D dengan reset —
   desainmu punya 65 buah, untuk register state, timer, counter tick, dan debounce).
3. **Klik kanan → Show As New Top** → KLayout hanya menampilkan sel itu saja.
4. Tekan `*` lalu `F2`. Sekarang kamu melihat bentuk fisik satu flip-flop.
5. Untuk kembali ke chip utama: klik kanan `traffic_light_core` → **Show As New Top**.

---

## 7. Mengukur ukuran (penggaris)

1. Klik tombol **Ruler** di toolbar atas.
2. Klik sekali di titik awal, klik sekali lagi di titik akhir.
3. Panjangnya muncul dalam **µm (mikrometer)**.
   Coba ukur sisi chip: hasilnya sekitar **200 µm** (0,2 mm), sesuai `DIE_AREA`
   di `config.json`.
4. Tekan **Esc** untuk berhenti mengukur. Hapus garis penggaris:
   menu **Edit → Clear All Rulers**  (atau `Ctrl + K`).

---

## 8. Mencari pin input/output

Pin chip kamu: `clk`, `rst_n`, `ped_btn` (input) dan `a_red`, `a_yellow`,
`a_green`, `b_red`, `b_yellow`, `b_green`, `ped_red`, `ped_green` (output).

- Pin terlihat sebagai garis pendek di **tepi luar chip** (kiri, kanan, bawah).
- Zoom ke tepi chip, nama pin ditulis di dekatnya (layer teks/label).

---

## 9. Menyimpan gambar untuk laporan

- Menu **File → Screenshot** (atau `Print`), lalu simpan sebagai PNG.
- Gambar seluruh chip yang sudah jadi juga tersedia di
  `librelane\layout_traffic_light_core.png`.

---

## 10. Alternatif: instal KLayout langsung di Windows (opsional)

Kalau mau lebih praktis (buka GDS dengan double-click, huruf lebih rapi):

1. Buka situs resmi **https://www.klayout.de** → menu **Download**.
2. Unduh installer **Windows 64-bit** (`klayout-…-win64-install.exe`), lalu instal.
3. Buka KLayout → **File → Open** → pilih
   `librelane\runs\run1\final\gds\traffic_light_core.gds`.
4. **File → Load Layer Properties** → pilih `librelane\sky130A.lyp`.
5. Lanjutkan dari **Langkah 3** di panduan ini.

---

## 11. Melihat subsistem `tl_debounce` saja

Selain chip lengkap, subsistem **tl_debounce** (synchronizer + debouncer
tombol) juga sudah dibuat GDS-nya sendiri, terpisah:

```
librelane\tl_debounce\runs\run1\final\gds\tl_debounce.gds
```

Buka di KLayout:

```powershell
powershell -ExecutionPolicy Bypass -File .\librelane\open_klayout.ps1 -Design tl_debounce
```

Jalankan ulang flow-nya (kalau `src\tl_debounce.sv` diubah):

```powershell
powershell -ExecutionPolicy Bypass -File .\librelane\run_librelane.ps1 -Design tl_debounce --run-tag run2
```

lalu buka hasilnya dengan `... open_klayout.ps1 -Design tl_debounce -Run run2`.

Yang bisa dicari di layout-nya:
- **4 pin** di tepi kiri: `clk`, `rst_n`, `btn_in`, `btn_press`.
- **24 flip-flop** `sky130_fd_sc_hd__dfrtp_2`: 2 untuk synchronizer
  (`sync1`, `sync2`), 1 `stable`, 1 `stable_q`, dan 20 untuk counter debounce
  `cnt` (karena DB_CYCLES = 1.000.000 butuh 20 bit).
- Ukuran die 100 × 100 µm (lebih kecil dari chip lengkap yang 200 × 200 µm).

Gambar jadinya: `librelane\tl_debounce\layout_tl_debounce.png`.

---

## 12. Kalau ada masalah

| Masalah | Solusi |
|---|---|
| `.librelaneopen_klayout.ps1: command not found` | Perintah diketik di terminal **Ubuntu/WSL** (prompt `rahman@...$`), padahal skrip `.ps1` khusus **PowerShell Windows** (prompt `PS D:\...>`). Buka PowerShell sesuai Langkah 1.2. Kalau tetap mau dari Ubuntu: `cd "/mnt/d/Rahman/Kuliah/S1 TK/Semester 3/APSISDIG/traffic_light_sim"` lalu `powershell.exe -ExecutionPolicy Bypass -File librelane/open_klayout.ps1` |
| `docker: ... cannot connect to the Docker daemon` | Docker Desktop belum menyala. Buka Docker Desktop, tunggu siap, ulangi. |
| `running scripts is disabled` | Jalankan `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`, lalu ulangi. |
| `File GDS tidak ditemukan` | Flow belum dijalankan. Jalankan `.\librelane\run_librelane.ps1 --run-tag run1`. |
| Jendela KLayout tidak muncul | Tunggu 10–15 detik. Cek taskbar (ikon pinguin/WSL). Pastikan Windows 11 dan WSL sudah update: `wsl --update`. |
| Yang terlihat cuma kotak kosong | Tekan `*` lalu `F2`. |
| Gambar terlalu ramai | Sembunyikan layer `met2`–`met5` (double-click di panel Layers). |

---

## Ringkasan super singkat

```powershell
.\librelane\open_klayout.ps1
```

Lalu di KLayout: tutup jendela **Tip** → tekan **`*`** → tekan **`F2`** →
scroll untuk zoom, tahan scroll + seret untuk geser.
