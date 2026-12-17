# Menjalankan flow RTL -> GDS LibreLane lewat Docker Desktop (dari Windows).
# PDK sky130 diunduh otomatis oleh ciel ke volume Docker "librelane-pdk".
#
# Pemakaian (dari folder proyek):
#   .\librelane\run_librelane.ps1 --run-tag run2                       -> chip lengkap (traffic_light_core)
#   .\librelane\run_librelane.ps1 -Design tl_debounce --run-tag run1   -> subsistem tl_debounce
#
# Hasil:
#   traffic_light_core : librelane\runs\<tag>\final\gds\traffic_light_core.gds
#   subsistem lain     : librelane\<Design>\runs\<tag>\final\gds\<Design>.gds
[CmdletBinding(PositionalBinding = $false)]
param(
    [string]$Design = "traffic_light_core",
    [Parameter(ValueFromRemainingArguments = $true)][string[]]$Rest
)

$proj = Split-Path -Parent $PSScriptRoot
if ($Design -eq "traffic_light_core") { $wd = "/work/librelane" }
else                                  { $wd = "/work/librelane/$Design" }

docker run --rm `
    -v "${proj}:/work" `
    -v librelane-pdk:/pdk `
    -w $wd `
    ghcr.io/librelane/librelane:3.0.17 `
    librelane --pdk-root /pdk config.json @Rest
