#!/usr/bin/env python3
"""Convertitore di un bundle Unity (miniatura eroe dei moduli TTS) in GLB alleggerito: bundle_a_glb.py in.unity3d out.glb [facce]"""
import sys, UnityPy, trimesh, numpy as np
import fast_simplification
f, out = sys.argv[1], sys.argv[2]; facce = int(sys.argv[3]) if len(sys.argv) > 3 else 30000
env = UnityPy.load(f)
ms = [o.read() for o in env.objects if o.type.name == "Mesh"]
m = max(ms, key=lambda x: len(x.m_Vertices) // 3 if x.m_Vertices else 0)
open("/tmp/_m.obj", "w").write(m.export())
t = trimesh.load("/tmp/_m.obj", force="mesh", process=False)
t = trimesh.Trimesh(t.vertices, t.faces, process=False)
t.merge_vertices(digits_vertex=5)
t.remove_unreferenced_vertices()
v, fc = fast_simplification.simplify(np.asarray(t.vertices, dtype=np.float32), np.asarray(t.faces, dtype=np.int32), target_count=facce)
t = trimesh.Trimesh(v, fc, process=True)
t.fix_normals()
_ = t.vertex_normals
t.visual = trimesh.visual.TextureVisuals(material=trimesh.visual.material.PBRMaterial(baseColorFactor=[0.82, 0.8, 0.76, 1.0], metallicFactor=0.0, roughnessFactor=0.85))
t.export(out)
print(len(t.faces))
