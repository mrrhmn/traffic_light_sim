# Membuka layout GDS di KLayout (tampilan grafis) TANPA instal apa pun.
# KLayout diambil dari image Docker LibreLane, jendelanya muncul lewat WSLg.
#
# Pemakaian (dari folder proyek):
#   .\librelane\open_klayout.ps1                              -> chip lengkap, hasil run1
#   .\librelane\open_klayout.ps1 -Run run2                    -> chip lengkap, hasil run2
#   .\librelane\open_klayout.ps1 -Design tl_debounce          -> subsistem tl_debounce
#
# Syarat: Docker Desktop sedang berjalan.
param(
    [string]$Design = "traffic_light_core",
    [string]$Run    = "run1"
)

$proj = Split-Path -Parent $PSScriptRoot
if ($Design -eq "traffic_light_core") { $sub = "" }
else                                  { $sub = "$Design/" }
$gds = "${sub}runs/$Run/final/gds/$Design.gds"

if (-not (Test-Path (Join-Path $PSScriptRoot $gds))) {
    Write-Host "File GDS tidak ditemukan: librelane\$($gds -replace '/', '\')" -ForegroundColor Red
    Write-Host "Jalankan flow dulu: .\librelane\run_librelane.ps1 -Design $Design --run-tag $Run"
    exit 1
}

Write-Host "Membuka KLayout untuk $Design ($Run)... (tunggu beberapa detik, jendela akan muncul)"
docker run --rm `
    -e DISPLAY=:0 `
    -e WAYLAND_DISPLAY=wayland-0 `
    -e XDG_RUNTIME_DIR=/mnt/wslg/runtime-dir `
    -v /run/desktop/mnt/host/wslg/.X11-unix:/tmp/.X11-unix `
    -v /run/desktop/mnt/host/wslg:/mnt/wslg `
    -v "${proj}:/work" `
    -w /work/librelane `
    ghcr.io/librelane/librelane:3.0.17 `
    klayout -l sky130A.lyp $gds
