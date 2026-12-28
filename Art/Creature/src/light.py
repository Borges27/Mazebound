import bpy,os
for im in bpy.data.images:
    if im.size[0]>1024:
        im.scale(1024,1024);im.filepath_raw=os.path.abspath('out/textures_1k/'+im.name.split('.')[0]+'.png');im.file_format='PNG';im.save()
        if im.packed_file:im.unpack(method='REMOVE')
        im.source='FILE';im.filepath=im.filepath_raw
c=bpy.data.collections['Creature']
for o in bpy.data.objects:o.select_set(o.name in c.objects)
bpy.ops.export_scene.fbx(filepath=os.path.abspath('export/Creature_1k.fbx'),use_selection=True,object_types={'ARMATURE','MESH'},apply_scale_options='FBX_SCALE_UNITS',add_leaf_bones=False,bake_anim=False,path_mode='COPY',embed_textures=True)
