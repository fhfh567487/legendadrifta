import numpy as np, trimesh, math
from pathlib import Path
from collections import defaultdict
OUT = Path(__file__).resolve().parents[1] / 'Assets' / 'Cars' / 'HachiRoku.glb'
OUT.parent.mkdir(parents=True, exist_ok=True)
parts = defaultdict(list)
materials = {
 'Paint': ([225,232,240,255], 0.72, 0.24),
 'Glass': ([20,38,56,255], 0.55, 0.16),
 'Rubber': ([10,12,16,255], 0.02, 0.92),
 'Rim': ([170,190,205,255], 0.88, 0.22),
 'DarkMetal': ([25,31,40,255], 0.72, 0.32),
 'Carbon': ([20,24,30,255], 0.42, 0.38),
 'Light': ([210,244,255,255], 0.22, 0.18),
 'RedLight': ([255,45,65,255], 0.18, 0.22),
 'Brake': ([205,52,54,255], 0.45, 0.3),
 'Chrome': ([215,225,230,255], 0.92, 0.18),
 'Black': ([4,6,9,255], 0.05, 0.8),
 'Decal': ([12,218,244,255], 0.35, 0.3),
}
def add(mesh, mat):
    if mesh is None or len(mesh.faces)==0: return
    mesh.remove_unreferenced_vertices()
    parts[mat].append(mesh)
def box(size, pos, mat, rot=None):
    m=trimesh.creation.box(extents=size)
    if rot is not None: m.apply_transform(rot)
    m.apply_translation(pos)
    add(m,mat)
def rot_axis(angle, axis):
    return trimesh.transformations.rotation_matrix(angle, axis)
def cylinder(radius, height, pos, mat, axis='x', sections=48):
    m=trimesh.creation.cylinder(radius=radius, height=height, sections=sections)
    if axis=='x': m.apply_transform(rot_axis(math.pi/2,[0,1,0]))
    elif axis=='y': m.apply_transform(rot_axis(math.pi/2,[1,0,0]))
    m.apply_translation(pos)
    add(m,mat)
def torus(major, minor, center, mat, axis='x', nu=64, nv=16):
    verts=[]; faces=[]
    for i in range(nu):
        u=2*math.pi*i/nu
        for j in range(nv):
            v=2*math.pi*j/nv
            rr=major+minor*math.cos(v)
            if axis=='x':
                p=[minor*math.sin(v), rr*math.cos(u), rr*math.sin(u)]
            elif axis=='z':
                p=[rr*math.cos(u),rr*math.sin(u),minor*math.sin(v)]
            else:
                p=[rr*math.cos(u),minor*math.sin(v),rr*math.sin(u)]
            verts.append(np.array(p)+np.array(center))
    for i in range(nu):
        for j in range(nv):
            a=i*nv+j; b=((i+1)%nu)*nv+j; c=((i+1)%nu)*nv+(j+1)%nv; d=i*nv+(j+1)%nv
            faces.extend([[a,b,d],[b,c,d]])
    add(trimesh.Trimesh(vertices=np.array(verts),faces=np.array(faces),process=True),mat)
def loft(stations, material, cross=40):
    verts=[]; faces=[]
    for z,w,cy,ry in stations:
        for k in range(cross):
            a=2*math.pi*k/cross
            cx=math.cos(a); sy=math.sin(a)
            x=w*math.copysign(abs(cx)**0.72,cx)
            y=cy+ry*math.copysign(abs(sy)**0.70,sy)
            verts.append([x,y,z])
    for r in range(len(stations)-1):
        for k in range(cross):
            a=r*cross+k; b=r*cross+(k+1)%cross
            c=(r+1)*cross+(k+1)%cross; d=(r+1)*cross+k
            faces.extend([[a,b,d],[b,c,d]])
    verts.append([0.0, stations[0][2], stations[0][0]])
    start_center = len(verts)-1
    for k in range(cross):
        faces.append([start_center, (k+1)%cross, k])
    verts.append([0.0, stations[-1][2], stations[-1][0]])
    end_center = len(verts)-1
    base = (len(stations)-1)*cross
    for k in range(cross):
        faces.append([end_center, base+k, base+(k+1)%cross])
    m=trimesh.Trimesh(vertices=np.array(verts),faces=np.array(faces),process=True)
    m.fix_normals()
    add(m,material)
def quad(points, mat, thickness=0.018):
    v=np.array(points,dtype=float)
    m=trimesh.Trimesh(vertices=v,faces=[[0,1,2],[0,2,3]],process=True)
    add(m,mat)
    for i in range(4):
        a=v[i]; b=v[(i+1)%4]; d=b-a; L=np.linalg.norm(d)
        if L>0:
            mid=(a+b)/2
            beam=trimesh.creation.box(extents=[thickness,thickness,L])
            direction=d/L
            q=trimesh.geometry.align_vectors([0,0,1], direction)
            if q is not None: beam.apply_transform(q)
            beam.apply_translation(mid)
            add(beam,'DarkMetal')
body_stations=[
 (-2.28,0.72,0.51,0.35),(-2.10,0.86,0.52,0.40),(-1.72,0.96,0.53,0.42),
 (-1.25,1.00,0.53,0.43),(-0.55,0.98,0.53,0.42),(0.30,0.99,0.53,0.42),
 (1.05,1.00,0.53,0.42),(1.60,0.96,0.52,0.41),(2.00,0.88,0.51,0.38),(2.23,0.70,0.49,0.32)
]
loft(body_stations,'Paint',48)
for side in [-1,1]:
    box((0.16,0.20,3.05),(side*0.99,0.28,-0.05),'Carbon')
    box((0.22,0.16,0.75),(side*0.99,0.23,1.93),'DarkMetal')
    box((0.22,0.16,0.70),(side*1.00,0.23,-1.95),'DarkMetal')
    box((0.035,0.045,1.05),(side*1.01,0.79,1.15),'Decal')
    box((0.045,0.035,1.35),(side*1.012,0.62,0.05),'Paint')
    box((0.11,0.08,0.22),(side*0.94,1.16,0.58),'DarkMetal')
    box((0.20,0.13,0.32),(side*1.02,1.22,0.61),'Paint')
cabin_stations=[
 (-1.03,0.68,1.12,0.15),(-0.78,0.78,1.27,0.39),(-0.42,0.72,1.31,0.42),
 (0.35,0.69,1.31,0.42),(0.72,0.73,1.26,0.38),(0.96,0.64,1.12,0.14)
]
loft(cabin_stations,'Glass',40)
loft([(-0.55,0.66,1.62,0.06),(0.38,0.64,1.62,0.06)],'Paint',40)
box((0.82,0.012,0.68),(0,1.684,-0.05),'DarkMetal')
for side in [-1,1]:
    x=side*0.706
    quad([[x,1.18,-0.78],[x*0.96,1.57,-0.48],[x*0.96,1.57,0.28],[x,1.18,0.58]],'Glass')
    quad([[x,1.18,0.67],[x*0.96,1.55,0.43],[x*0.96,1.55,0.78],[x,1.16,0.88]],'Glass')
    box((0.045,0.055,0.27),(side*1.013,0.91,-0.18),'Chrome')
    box((0.03,0.035,0.55),(side*1.018,0.49,-0.02),'Decal')
    box((0.018,0.045,0.13),(side*1.125,1.23,0.62),'Light')
quad([[-0.59,1.22,0.76],[0.59,1.22,0.76],[0.48,1.56,0.35],[-0.48,1.56,0.35]],'Glass')
quad([[-0.57,1.20,-0.86],[0.57,1.20,-0.86],[0.48,1.55,-0.52],[-0.48,1.55,-0.52]],'Glass')
for side in [-1,1]:
    box((0.035,0.025,1.05),(side*0.53,0.962,1.44),'DarkMetal')
    for k in range(4):
        box((0.20,0.018,0.035),(side*0.55,0.99,0.98-k*0.105),'Black')
box((0.12,0.025,0.08),(0,0.962,2.07),'Chrome')
box((1.84,0.30,0.18),(0,0.42,2.19),'Paint')
box((1.48,0.26,0.07),(0,0.63,2.285),'Black')
box((0.92,0.24,0.04),(0,0.57,2.33),'DarkMetal')
for i in range(8):
    box((0.018,0.20,0.025),(-0.42+i*0.12,0.57,2.36),'Rim')
box((2.12,0.07,0.36),(0,0.24,2.20),'Carbon')
box((0.66,0.13,0.18),(0,0.31,2.38),'Carbon')
for side in [-1,1]:
    box((0.55,0.18,0.09),(side*0.68,0.80,2.16),'Light')
    box((0.35,0.06,0.11),(side*0.72,0.68,2.20),'Decal')
    box((0.22,0.14,0.10),(side*0.82,0.46,2.25),'Black')
box((1.90,0.28,0.18),(0,0.42,-2.14),'Paint')
box((1.42,0.13,0.09),(0,0.86,-2.245),'RedLight')
for side in [-1,1]:
    box((0.30,0.16,0.10),(side*0.70,0.86,-2.25),'RedLight')
box((1.88,0.18,0.30),(0,0.20,-2.17),'Carbon')
for side in [-1,1]:
    cylinder(0.095,0.17,(side*0.64,0.31,-2.30),'Chrome',axis='z',sections=32)
    cylinder(0.064,0.18,(side*0.64,0.31,-2.33),'Black',axis='z',sections=32)
for side in [-1,1]:
  for z in [-1.34,1.34]:
    cx=side*1.06; cy=0.43
    torus(0.335,0.145,(cx,cy,z),'Rubber',nu=64,nv=20)
    torus(0.385,0.012,(side*1.205,cy,z),'DarkMetal',nu=64,nv=8)
    torus(0.265,0.028,(side*1.215,cy,z),'Rim',nu=64,nv=12)
    cylinder(0.255,0.095,(side*1.19,cy,z),'DarkMetal',axis='x')
    cylinder(0.215,0.07,(side*1.245,cy,z),'Rim',axis='x')
    cylinder(0.09,0.13,(side*1.285,cy,z),'Chrome',axis='x',sections=32)
    for k in range(10):
        a=2*math.pi*k/10
        yy=cy+math.sin(a)*0.145
        zz=z+math.cos(a)*0.145
        beam=trimesh.creation.box(extents=[0.055,0.31,0.055])
        beam.apply_transform(rot_axis(a,[1,0,0]))
        beam.apply_translation([side*1.295,yy,zz])
        add(beam,'Rim')
    cylinder(0.235,0.025,(side*1.13,cy,z),'Chrome',axis='x')
    box((0.09,0.27,0.12),(side*1.305,cy+0.10,z+0.18),'Brake')
    torus(0.31,0.012,(side*0.91,cy,z),'DarkMetal',nu=48,nv=8)
for side in [-1,1]:
  for z in [-1.34,1.34]:
    for k in range(13):
      a=math.radians(18+k*(144/12))
      yy=0.43+0.53*math.sin(a)
      zz=z+0.53*math.cos(a)
      box((0.045,0.055,0.085),(side*1.012,yy,zz),'Carbon',rot_axis(-a,[1,0,0]))
for side in [-1,1]:
    box((0.09,0.42,0.10),(side*0.68,1.16,-1.78),'Carbon')
    box((0.09,0.42,0.10),(side*0.68,1.16,-1.94),'Carbon')
box((2.18,0.12,0.43),(0,1.43,-1.86),'Carbon')
box((2.00,0.045,0.10),(0,1.50,-1.86),'Decal')
for side in [-1,1]:
    box((0.07,0.25,0.45),(side*1.08,1.50,-1.86),'DarkMetal')
for side in [-1,1]:
    box((0.05,0.025,0.56),(side*0.28,1.013,0.94),'DarkMetal')
box((0.22,0.06,0.06),(0,1.59,0.11),'DarkMetal')
box((0.10,0.10,0.10),(0,0.19,2.39),'RedLight')
box((0.10,0.10,0.10),(0,0.19,-2.34),'RedLight')
scene=trimesh.Scene(base_frame='HachiRokuRoot')
for mat_name, meshes in parts.items():
    merged=trimesh.util.concatenate(meshes)
    merged.remove_unreferenced_vertices()
    rgba, metallic, roughness=materials[mat_name]
    material=trimesh.visual.material.PBRMaterial(
        name=mat_name, baseColorFactor=rgba, metallicFactor=metallic,
        roughnessFactor=roughness,
        doubleSided=(mat_name in ['Glass','Light','RedLight','Decal'])
    )
    merged.visual=trimesh.visual.TextureVisuals(material=material)
    scene.add_geometry(merged, geom_name=mat_name, node_name=mat_name, parent_node_name='HachiRokuRoot')
scene.metadata['asset_name']='Hachi-Roku JDM Drift Coupe'
scene.metadata['front_axis']='+Z (game root rotates the car by PI)'
scene.export(OUT, file_type='glb')
check=trimesh.load(OUT, force='scene')
bounds=check.bounds
print('saved',OUT,OUT.stat().st_size,'bytes')
print('geometry count',len(check.geometry),'triangles',sum(len(g.faces) for g in check.geometry.values()))
print('bounds',bounds,'extent',bounds[1]-bounds[0])
print('meshes',list(check.geometry.keys()))
