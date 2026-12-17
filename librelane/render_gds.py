# Render GDS ke PNG dengan KLayout (dijalankan di dalam container LibreLane).
# Pemakaian: klayout -zz -rd gds=<file.gds> -rd lyp=<file.lyp> -rd out=<file.png> -r render_gds.py
import pya

lv = pya.LayoutView()
lv.set_config("background-color", "#ffffff")
lv.set_config("grid-visible", "false")
lv.load_layout(gds, 0)
if lyp:
    lv.load_layer_props(lyp)
lv.max_hier()
lv.zoom_fit()
lv.save_image(out, 2000, 2000)
