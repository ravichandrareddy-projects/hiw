"""Local seam ease for arm swing and raised-arm poses, plus a fitted sock opening."""
import bpy
import numpy as np


def ease_seams(name):
    sc=bpy.data.scenes["HIW "+name]
    bpy.context.window.scene=sc
    tee=sc.objects[name+" Training Tee"]
    if tee.get("HIW seam finish"): return
    p=coords(tee)
    x,y,z=p.T
    if name=="Adam":
        zone=np.exp(-((abs(x)-.212)/.052)**2-((y-.047)/.047)**2-((z-1.342)/.058)**2)
        amount=.011*zone
    else:
        zone=np.exp(-((abs(x)-.062)/.050)**2-((y-.023)/.042)**2-((z-1.339)/.045)**2)
        amount=.011*zone
    normal=np.array([v.normal[:] for v in tee.data.vertices])
    shift=normal*amount[:,None]
    for k in tee.data.shape_keys.key_blocks:
        k.data.foreach_set("co",(key_points(k)+shift).astype(np.float32).ravel())
    tee.data.vertices.foreach_set("co",(p+shift).astype(np.float32).ravel())
    tee.data.update()
    shoe=sc.objects[name+" Trainers"]
    p=coords(shoe)
    shift=np.zeros_like(p)
    for part in components(shoe.data)[2:]:
        q=p[part]
        center=np.median(q[:,:2],axis=0)
        amount=.32*np.clip((q[:,2]-q[:,2].min())/.043,0,1)
        shift[part,:2]=(center-q[:,:2])*amount[:,None]
    for k in shoe.data.shape_keys.key_blocks:
        k.data.foreach_set("co",(key_points(k)+shift).astype(np.float32).ravel())
    shoe.data.vertices.foreach_set("co",(p+shift).astype(np.float32).ravel())
    shoe.data.update()
    tee["HIW seam finish"]=True


def sleeve_morph_ease(name):
    if name!="Eve": return
    tee=bpy.data.objects[name+" Training Tee"]
    if tee.get("HIW sleeve morph ease"): return
    x,y,z=coords(tee).T
    region=np.exp(-((abs(x)-.172)/.047)**2-((y+.044)/.035)**2-((z-1.169)/.044)**2)
    normals=np.array([v.normal[:] for v in tee.data.vertices])
    for label in ("Arm_Size","Body_Weight","Muscle_Mass"):
        key=tee.data.shape_keys.key_blocks[label]
        adjusted=key_points(key)+normals*(.014*region[:,None])
        key.data.foreach_set("co",adjusted.astype(np.float32).ravel())
    tee.data.update()
    tee["HIW sleeve morph ease"]=True

