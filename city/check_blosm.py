import sys, bpy

sys.path.insert(0, "/tmp")
import addon_utils

addon_utils.enable("blosm", default_set=True)
s = bpy.context.scene.blosm
s.progressiveImport = False
s.dataType = "osm"
bpy.context.preferences.addons["blosm"].preferences.dataDir = "/tmp"
s.mode = "3Dsimple"
s.loadMissingMembers = False
s.osmSource = "file"
s.osmFilepath = "/tmp/d.osm"
print(bpy.ops.blosm.import_data(), len(bpy.data.objects))
