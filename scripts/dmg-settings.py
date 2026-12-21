# Read by dmgbuild. See scripts/release.sh.
format = "UDZO"
files = [".build/LeafQL.app", "Resources/Install Guide.html"]
hide_extensions = ["Install Guide.html"]
symlinks = {"Applications": "/Applications"}
icon = "Resources/LeafQL.icns"
background = "Resources/dmg-background.tiff"
window_rect = ((200, 200), (600, 508))
default_view = "icon-view"
icon_size = 112
text_size = 13
icon_locations = {"LeafQL.app": (150, 165), "Applications": (450, 165), "Install Guide.html": (125, 345)}
