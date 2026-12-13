"""Finder layout for the local mSOUND preview image (dmgbuild settings)."""

import os

application = defines["app"]
format = "UDZO"
filesystem = "HFS+"
files = [application]
symlinks = {"Applications": "/Applications"}
background = defines["background"]
icon_locations = {os.path.basename(application): (169, 230), "Applications": (503, 230)}
window_rect = ((220, 150), (672, 350))
default_view = "icon-view"
icon_size = 88
text_size = 13
show_status_bar = False
show_tab_view = False
show_toolbar = False
show_pathbar = False
show_sidebar = False
