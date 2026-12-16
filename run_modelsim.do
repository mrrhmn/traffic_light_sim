# =====================================================================
# run_modelsim.do
# Skrip otomatis untuk kompilasi, simulasi, dan menampilkan waveform
# di ModelSim (Intel FPGA Edition) untuk traffic_light_core.
# =====================================================================

# Bersihkan simulasi sebelumnya jika ada
quit -sim

# Buat library work jika belum ada
if {![file exists work]} {
    vlib work
}

# 1. Kompilasi semua file SystemVerilog (RTL + Testbench)
vlog -sv src/tl_tick_gen.sv src/tl_debounce.sv src/traffic_light_core.sv tb/traffic_light_tb.sv

# 2. Mulai simulasi dengan akses penuh ke sinyal internal (+acc)
vsim -voptargs="+acc" work.traffic_light_tb

# Supaya ModelSim tidak menanyakan "Quit?" saat $finish terpanggil
onfinish stop

# 3. Tambahkan sinyal ke jendela Wave (sesuai Gambar 6.1 & 6.2 laporan)
add wave -divider "Clock & Reset"
add wave -noupdate /traffic_light_tb/clk
add wave -noupdate /traffic_light_tb/rst_n

add wave -divider "FSM & Internal"
add wave -noupdate /traffic_light_tb/dut/state
add wave -noupdate -radix unsigned /traffic_light_tb/dut/timer
add wave -noupdate /traffic_light_tb/dut/ped_req
add wave -noupdate /traffic_light_tb/dut/next_b

add wave -divider "Lampu Jalan A"
add wave -noupdate -color Red    /traffic_light_tb/a_red
add wave -noupdate -color Yellow /traffic_light_tb/a_yellow
add wave -noupdate -color Green  /traffic_light_tb/a_green

add wave -divider "Lampu Jalan B"
add wave -noupdate -color Red    /traffic_light_tb/b_red
add wave -noupdate -color Yellow /traffic_light_tb/b_yellow
add wave -noupdate -color Green  /traffic_light_tb/b_green

add wave -divider "Lampu Pejalan & Tombol"
add wave -noupdate -color Red    /traffic_light_tb/ped_red
add wave -noupdate -color Green  /traffic_light_tb/ped_green
add wave -noupdate -color Cyan   /traffic_light_tb/ped_btn

# 4. Jalankan simulasi sampai selesai ($finish)
run -all

# 5. Tampilkan seluruh rentang waveform (0 - 36856 ns)
wave zoom full
