import gdsfactory as gf
from gdsfactory.technology import LayerViews

gf.gpdk.PDK.activate()

c = gf.Component("link")
gc = c << gf.components.grating_coupler_elliptical()
wg = c << gf.components.straight(length=40)
pd = c << gf.components.ge_detector_straight_si_contacts(length=40)

wg.connect("o1", gc.ports["o1"])
pd.connect("o1", wg.ports["o2"])

c.write_gds("link.gds")
LayerViews(filepath=gf.get_active_pdk().layer_views).to_lyp("link.lyp")
