from head import *
exec(open('hair.py').read())
exec(open('jacket.py').read())
exec(open('gear.py').read())
# Only include the shoulders and upper jacket in this head review.
for mesh in objects.values():
 if mesh in [skin,eye,socket,lashes,goldmesh,lock,cap,wrap]:continue
 keep=[i for i,f in enumerate(mesh.f) if max(mesh.p[j][1] for j in f)>130]
 verts=sorted(set(j for i in keep for j in mesh.f[i]))
 mapping={j:k for k,j in enumerate(verts)}
 mesh.f=[[mapping[j] for j in mesh.f[i]] for i in keep]
 mesh.c=[mesh.c[i] for i in keep];mesh.p=[mesh.p[j] for j in verts];mesh.w=[mesh.w[j] for j in verts]
maps={skin.name:facesuv,eye.name:eyeuv,lock.name:lockuv}
def atlas(mesh):
 result=[]
 for f in mesh.f:
  points=np.array([mesh.p[k] for k in f])
  x,y,z=points.T
  n=np.sum(np.cross(points,np.roll(points,-1,axis=0)),axis=0)
  # Cylindrical UVs for the scarf and the hairline. Keep the seam under the knot.
  if mesh in [wrap,cap] and abs(n[1])<np.linalg.norm(n)*.971:
   u=np.arctan2(x,z-4)/(2*pi)
   if np.ptp(u)>.5:u[u<0]+=1
   coords=np.column_stack((u*(3 if mesh==wrap else 6),y/(21 if mesh==wrap else 14)))
  else:
   coords=np.delete(points,np.argmax(abs(n)),axis=1)/20
  result.append(coords)
 return result
for m in objects.values():
 if m.name not in maps and m not in [socket,lashes] and m.mat!=1:maps[m.name]=atlas(m)

publish()
pickle.dump(maps,open('uv.pkl','wb'))
