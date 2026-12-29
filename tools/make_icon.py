"""アイコン（いちごケーキ）を描くスクリプト。使い方: python make_icon.py"""
import bpy, os, math
H=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.join(H,'models','cake.glb'))
s=bpy.context.scene
bpy.ops.object.camera_add(location=(0,-2.1,1.5),rotation=(math.radians(59),0,0)); s.camera=bpy.context.object; s.camera.data.lens=62
bpy.ops.object.light_add(type='AREA',location=(-1.5,-1.5,3)); l=bpy.context.object.data; l.energy=110; l.size=2
w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(1,.85,.7,1); w.node_tree.nodes['Background'].inputs[1].default_value=.5
s.render.engine='CYCLES'; s.cycles.samples=24; s.cycles.device='CPU'; s.render.film_transparent=True
s.view_settings.view_transform='Standard'
s.render.resolution_x=s.render.resolution_y=256; s.render.filepath=os.path.join(H,'icon.png'); bpy.ops.render.render(write_still=True)
