"""
golden_model.py
Model acuan (golden model) untuk traffic_light_core.

Tugas file ini:
  1. Memodelkan perilaku traffic light langsung dari spesifikasi
     (bukan menyalin RTL), per 1 tick = 1 detik.
  2. Menyusun skenario uji (kapan tombol ditekan, bouncing, reset).
  3. Menulis vektor uji untuk testbench:
       vectors/n_ticks.mem  : jumlah tick (heksadesimal)
       vectors/stim.mem     : stimulus tiap tick -> {skenario[3:0], kode[3:0]}
       vectors/expected.mem : hasil yang diharapkan sesudah tiap tick
                              -> {state[2:0], lampu[7:0]}
                              (indeks 0 = kondisi tepat setelah reset)

Urutan bit lampu (MSB -> LSB):
  a_red a_yellow a_green b_red b_yellow b_green ped_red ped_green

Cara menjalankan (dari folder utama proyek):
  python tb/golden_model.py
"""

from pathlib import Path

# ---------------------------------------------------------------------
# Parameter waktu, dalam detik (HARUS sama dengan parameter DUT di testbench)
# ---------------------------------------------------------------------
T_GREEN  = 10   # hijau normal
T_MIN    = 5    # hijau minimum sebelum tombol dilayani
T_YELLOW = 3    # kuning
T_ALLRED = 1    # semua merah (jeda pengaman)
T_WALK   = 7    # pejalan hijau
T_FLASH  = 3    # pejalan hijau berkedip

# ---------------------------------------------------------------------
# Kode state (HARUS sama dengan enum state_t di RTL)
# ---------------------------------------------------------------------
S_A_GREEN, S_A_YELLOW, S_B_GREEN, S_B_YELLOW, S_ALL_RED, S_PED_WALK, S_PED_FLASH = range(7)
NAMA_STATE = ["S_A_GREEN", "S_A_YELLOW", "S_B_GREEN", "S_B_YELLOW",
              "S_ALL_RED", "S_PED_WALK", "S_PED_FLASH"]

DURASI = {
    S_A_GREEN: T_GREEN, S_A_YELLOW: T_YELLOW,
    S_B_GREEN: T_GREEN, S_B_YELLOW: T_YELLOW,
    S_ALL_RED: T_ALLRED, S_PED_WALK: T_WALK, S_PED_FLASH: T_FLASH,
}

# Warna lampu tiap state: (Jalan A, Jalan B, pejalan)
WARNA = {
    S_A_GREEN:   ("hijau",  "merah",  "merah"),
    S_A_YELLOW:  ("kuning", "merah",  "merah"),
    S_B_GREEN:   ("merah",  "hijau",  "merah"),
    S_B_YELLOW:  ("merah",  "kuning", "merah"),
    S_ALL_RED:   ("merah",  "merah",  "merah"),
    S_PED_WALK:  ("merah",  "merah",  "hijau"),
    S_PED_FLASH: ("merah",  "merah",  "kedip"),
}

# ---------------------------------------------------------------------
# Kode stimulus untuk satu interval tick (HARUS sama dengan testbench)
# ---------------------------------------------------------------------
NONE   = 0  # tombol tidak ditekan
PRESS  = 1  # tekan bersih
BOUNCE = 2  # tekan dengan pantulan (tetap dihitung 1 kali tekan)
GLITCH = 3  # pulsa sangat pendek (bukan tekanan, harus diabaikan)
RESET  = 4  # reset di tengah interval

# Nama skenario (HARUS sama urutannya dengan nama_skenario di testbench)
SKENARIO = [
    "Kondisi awal setelah reset",
    "Siklus normal tanpa tombol",
    "Tombol sebelum T_MIN (A hijau)",
    "Tombol setelah T_MIN (B hijau)",
    "Tombol saat lampu kuning",
    "Tombol ditekan berkali-kali",
    "Tombol bouncing dan glitch",
    "Reset di tengah fase pejalan",
]

# Transisi FSM yang sah (untuk cek cakupan)
TRANSISI = [
    (S_A_GREEN, S_A_YELLOW), (S_A_YELLOW, S_B_GREEN), (S_A_YELLOW, S_ALL_RED),
    (S_B_GREEN, S_B_YELLOW), (S_B_YELLOW, S_A_GREEN), (S_B_YELLOW, S_ALL_RED),
    (S_ALL_RED, S_PED_WALK), (S_PED_WALK, S_PED_FLASH),
    (S_PED_FLASH, S_A_GREEN), (S_PED_FLASH, S_B_GREEN),
]


class TrafficLightModel:
    """Model perilaku per detik, ditulis dari spesifikasi."""

    def __init__(self):
        self.reset()
        self.transisi_terjadi = set()

    def reset(self):
        self.state   = S_A_GREEN
        self.elapsed = 0    # detik yang sudah dijalani di fase sekarang
        self.ped_req = 0    # ada permintaan menyeberang
        self.next_b  = 0    # 1 = setelah fase pejalan, giliran B hijau

    def lampu(self):
        """8 bit lampu sesuai warna state sekarang."""
        kode_kendaraan = {"merah": 0b100, "kuning": 0b010, "hijau": 0b001}
        a, b, p = WARNA[self.state]
        if p == "merah":
            kode_pejalan = 0b10
        elif p == "hijau":
            kode_pejalan = 0b01
        else:   # kedip: menyala pada detik ke-0, 2, ... dari fase ini
            kode_pejalan = 0b01 if self.elapsed % 2 == 0 else 0b00
        return (kode_kendaraan[a] << 5) | (kode_kendaraan[b] << 2) | kode_pejalan

    def vektor(self):
        """Vektor yang dibandingkan testbench: {state, lampu}."""
        return (self.state << 8) | self.lampu()

    def step(self, kode):
        """Satu interval tick: stimulus terjadi dulu, lalu tick (1 detik)."""
        if kode == RESET:
            self.reset()
        if kode in (PRESS, BOUNCE):
            self.ped_req = 1

        s = self.state
        lama = self.elapsed + 1     # lama fase ini setelah tick ini

        # Fase selesai jika durasinya habis, atau (khusus hijau) ada
        # permintaan menyeberang dan hijau sudah menyala minimal T_MIN
        selesai = (lama == DURASI[s])
        if s in (S_A_GREEN, S_B_GREEN) and self.ped_req and lama >= T_MIN:
            selesai = True

        if not selesai:
            self.elapsed = lama
            return

        if s == S_A_GREEN:
            berikut = S_A_YELLOW
        elif s == S_A_YELLOW:
            berikut = S_ALL_RED if self.ped_req else S_B_GREEN
        elif s == S_B_GREEN:
            berikut = S_B_YELLOW
        elif s == S_B_YELLOW:
            berikut = S_ALL_RED if self.ped_req else S_A_GREEN
        elif s == S_ALL_RED:
            berikut = S_PED_WALK
        elif s == S_PED_WALK:
            berikut = S_PED_FLASH
        else:   # S_PED_FLASH
            berikut = S_B_GREEN if self.next_b else S_A_GREEN

        # Setelah pejalan, hijau diberikan ke jalan yang belum dapat giliran
        if berikut == S_ALL_RED:
            self.next_b = 1 if s == S_A_YELLOW else 0
        # Permintaan selesai dilayani
        if s == S_PED_FLASH:
            self.ped_req = 0

        self.transisi_terjadi.add((s, berikut))
        self.state   = berikut
        self.elapsed = 0


class PenyusunSkenario:
    """Menjalankan model sambil mencatat stimulus dan hasil yang diharapkan."""

    def __init__(self):
        self.m       = TrafficLightModel()
        self.stim    = []                   # indeks 0 = tick ke-1
        self.harap   = [self.m.vektor()]    # indeks 0 = setelah reset
        self.rentang = {0: (0, 0)}          # skenario -> (tick awal, tick akhir)

    def tick(self, sc, kode=NONE):
        self.m.step(kode)
        self.stim.append((sc, kode))
        self.harap.append(self.m.vektor())
        awal = self.rentang.get(sc, (len(self.stim), 0))[0]
        self.rentang[sc] = (awal, len(self.stim))

    def tunggu(self, sc, kondisi, batas=200):
        """Tick tanpa tombol sampai kondisi model terpenuhi."""
        for _ in range(batas):
            if kondisi(self.m):
                return
            self.tick(sc)
        raise RuntimeError(f"Skenario {sc}: kondisi tidak tercapai")


def di(state, elapsed=None):
    """Kondisi: model berada di state tertentu (dan detik ke-elapsed)."""
    return lambda m: m.state == state and (elapsed is None or m.elapsed == elapsed)


def susun_skenario():
    p = PenyusunSkenario()

    # 1. Siklus normal: A -> kuning -> B -> kuning -> A
    p.tick(1)
    p.tunggu(1, di(S_B_GREEN))
    p.tunggu(1, di(S_A_GREEN))

    # 2. Tekan saat A hijau baru 1 detik (< T_MIN): hijau harus tetap
    #    menyala sampai T_MIN, lalu kuning -> fase pejalan -> B hijau
    p.tunggu(2, di(S_A_GREEN, 1))
    p.tick(2, PRESS)
    p.tunggu(2, di(S_B_GREEN))

    # 3. Tekan saat B hijau sudah 7 detik (> T_MIN): langsung kuning
    #    pada tick berikutnya -> fase pejalan -> A hijau
    p.tunggu(3, di(S_B_GREEN, 7))
    p.tick(3, PRESS)
    p.tunggu(3, di(S_A_GREEN))

    # 4. Tekan saat A kuning: setelah kuning masuk fase pejalan
    p.tunggu(4, di(S_A_YELLOW, 1))
    p.tick(4, PRESS)
    p.tunggu(4, di(S_B_GREEN))

    # 5. Tekan berkali-kali (saat hijau dan selama fase pejalan):
    #    tetap hanya SATU fase pejalan, lalu siklus normal lagi
    p.tick(5, PRESS)
    p.tick(5, PRESS)
    p.tick(5, PRESS)
    p.tunggu(5, di(S_PED_WALK, 2))
    p.tick(5, PRESS)
    p.tunggu(5, di(S_PED_FLASH, 1))
    p.tick(5, PRESS)
    p.tunggu(5, di(S_A_GREEN))
    p.tunggu(5, di(S_B_GREEN))

    # 6. Glitch saat B hijau (harus diabaikan: B hijau penuh 10 detik),
    #    lalu tekanan yang memantul saat A hijau (dihitung 1 kali)
    p.tunggu(6, di(S_B_GREEN, 2))
    p.tick(6, GLITCH)
    p.tunggu(6, di(S_A_GREEN, 6))
    p.tick(6, BOUNCE)
    p.tunggu(6, di(S_B_GREEN))

    # 7. Reset saat fase pejalan: kembali ke A hijau, permintaan hilang,
    #    sehingga A hijau berjalan penuh 10 detik
    p.tunggu(7, di(S_B_GREEN, 6))
    p.tick(7, PRESS)
    p.tunggu(7, di(S_PED_WALK, 3))
    p.tick(7, RESET)
    p.tunggu(7, di(S_B_GREEN))

    return p


def main():
    p = susun_skenario()
    folder = Path(__file__).parent / "vectors"
    folder.mkdir(exist_ok=True)

    n = len(p.stim)
    (folder / "n_ticks.mem").write_text(f"{n:04x}\n")
    (folder / "stim.mem").write_text("".join(f"{sc:x}{kode:x}\n" for sc, kode in p.stim))
    (folder / "expected.mem").write_text("".join(f"{v:03x}\n" for v in p.harap))

    print(f"Vektor ditulis ke {folder} ({n} tick)\n")
    print("Skenario:")
    for sc, nama in enumerate(SKENARIO):
        awal, akhir = p.rentang[sc]
        print(f"  {sc}. {nama:<32} tick {awal:>3} .. {akhir:>3}")

    print("\nCakupan transisi pada vektor:")
    semua = True
    for a, b in TRANSISI:
        ada = (a, b) in p.m.transisi_terjadi
        semua &= ada
        print(f"  {NAMA_STATE[a]:<12} -> {NAMA_STATE[b]:<12} : {'ada' if ada else 'BELUM'}")
    if not semua:
        raise SystemExit("Skenario belum mencakup semua transisi")


if __name__ == "__main__":
    main()
