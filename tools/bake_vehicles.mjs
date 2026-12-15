// Offline conversion in an isolated folder. See docs/assets.md for source versions.
// Flatten transforms, weld each part, simplify and bake the palette into one draw.
import { Document, NodeIO } from '@gltf-transform/core';
import { ALL_EXTENSIONS } from '@gltf-transform/extensions';
import { MeshoptDecoder, MeshoptSimplifier } from 'meshoptimizer';
import sharp from 'sharp';

await Promise.all([MeshoptDecoder.ready, MeshoptSimplifier.ready]);
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS)
  .registerDependencies({ 'meshopt.decoder': MeshoptDecoder });

const vehicles = [
  ['conquer', 'original.glb', [0.16, 0.31, 0.32]],
  ['doutrive', 'cars.glb', [0.36, 0.107, 0.051]],
  ['bokaroo', 'bokaroo.glb', [0.28, 0.25, 0.115]],
  ['shvan', 'shvan.glb', [0.48, 0.435, 0.32]],
];

function worldPosition(matrix, [x, y, z]) {
  return [0, 1, 2].map(i => matrix[i]*x + matrix[i+4]*y + matrix[i+8]*z + matrix[i+12]);
}

async function palette(mat, paint) {
  const name = mat.getName().toLowerCase();
  if (/bodymat|paint_/.test(name)) return () => paint;
  if (/transperent/.test(name)) return (_, y) =>
    y > 1.07 ? [0.035, 0.076, 0.098] : [0.40, 0.365, 0.29];
  const factor = mat.getBaseColorFactor().slice(0, 3);
  const tex = mat.getBaseColorTexture();
  if (!tex) return () => factor;
  const pixels = await sharp(tex.getImage()).resize(256,256,{fit:'fill'})
    .removeAlpha().toColourspace('srgb').raw().toBuffer();
  return ([u,v]) => {
    const offset = 3 * ((Math.floor(u*256)&255) + 256*(Math.floor(v*256)&255));
    return factor.map((k,i) => k*(pixels[offset+i]/255)**2.2);
  };
}

async function bake([id, file, paint]) {
  const src = await io.read(file);
  const positions = [], colors = [], indices = [];
  for (const node of src.getRoot().listNodes()) {
    if (!node.getMesh() || (id === 'doutrive' && !node.getName().startsWith('doutrive_'))) continue;
    const matrix = node.getWorldMatrix();
    for (const prim of node.getMesh().listPrimitives()) {
      const mat = prim.getMaterial();
      // Windows are opaque on mobile.
      if (/interior/i.test(mat.getName())) continue;
      const sample = await palette(mat, paint);
      const pos = prim.getAttribute('POSITION'), uv = prim.getAttribute('TEXCOORD_0');
      const remap = [], unique = new Map(), vertices = [], shades = [];
      for (let i=0; i<pos.getCount(); i++) {
        const [x,y,z] = worldPosition(matrix,pos.getElement(i,[]));
        const p = id === 'doutrive' ? [x,y,z] : [-z,y,x];
        const key = p.map(a=>Math.round(a*5000)).join('/');
        if (!unique.has(key)) {
          unique.set(key,unique.size);
          vertices.push(...p);
          const rgb = sample(uv ? uv.getElement(i,[]) : [0,0],y);
          const dust = Math.max(0, 0.74-y)*0.32;
          const wear = (Math.sin(x*5+y*3)+Math.cos(z*8-y*4))*0.055;
          const rust = rgb===paint ? Math.max(0, wear*6 + dust - 0.32) : 0;
          for (let j=0;j<3;j++) {
            const base = rgb[j]*(0.84+wear) + 0.009;
            const aged = base*(1-dust-rust)+dust*[0.18,0.14,0.1][j]+rust*[0.25,0.085,0.035][j];
            shades.push(Math.min(1,aged));
          }
        }
        remap.push(unique.get(key));
      }
      const raw = Uint32Array.from(prim.getIndices().getArray(), v=>remap[v]);
      const target = Math.max(3, Math.floor(raw.length*0.34/3)*3);
      const [reduced] = MeshoptSimplifier.simplify(raw,new Float32Array(vertices),3,target,0.016);
      const compact = new Map();
      for (const v of reduced) {
        if (!compact.has(v)) {
          compact.set(v,positions.length/3);
          positions.push(...vertices.slice(v*3,v*3+3));
          colors.push(...shades.slice(v*3,v*3+3));
        }
        indices.push(compact.get(v));
      }
    }
  }
  if (!indices.length) throw Error('Missing '+id);
  const origin = [0,1,2].map(axis=>{
    const values = positions.filter((_,i)=>i%3===axis);
    return axis===1 ? Math.min(...values) : (Math.min(...values)+Math.max(...values))/2;
  });
  const doc = new Document(), buffer = doc.createBuffer();
  const acc = (type, data) => doc.createAccessor().setType(type).setArray(data).setBuffer(buffer);
  const primitive = doc.createPrimitive()
    .setAttribute('POSITION',acc('VEC3',Float32Array.from(positions,(p,i)=>p-origin[i%3])))
    .setAttribute('COLOR_0',acc('VEC3',new Float32Array(colors)))
    .setIndices(acc('SCALAR',new Uint16Array(indices)))
    .setMaterial(doc.createMaterial().setRoughnessFactor(0.86).setMetallicFactor(0));
  doc.createScene().addChild(doc.createNode(id).setMesh(doc.createMesh(id).addPrimitive(primitive)));
  doc.getRoot().setDefaultScene(doc.getRoot().listScenes()[0]);
  doc.getRoot().setExtras({credit:'Daniel Zhabotinsky / CC BY 4.0 / adapted for AfterFallZ, see docs/assets.md'});
  await io.write(id+'-field.glb',doc);
  console.log(id,indices.length/3,'triangles');
}
for (const spec of vehicles) await bake(spec);
