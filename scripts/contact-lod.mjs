// Keep the surviving vertices on the texture seams and weight the head more heavily.
import fs from 'node:fs';
import {MeshoptSimplifier as mesh} from '../build/tripo-py/node_modules/meshoptimizer/meshopt_simplifier.js';
await mesh.ready;
const data=fs.readFileSync(0);
const count=data.readUInt32LE(0);
const positions=new Float32Array(data.buffer,data.byteOffset+4,count*3);
const colors=new Float32Array(data.buffer,data.byteOffset+4+count*12,count*3);
const indices=new Uint32Array(data.buffer,data.byteOffset+4+count*24);
const [out]=mesh.simplifyWithAttributes(indices,positions,3,colors,3,[.16,.16,.16],null,Number(process.argv[2])*3,1,['RegularizeLight']);
process.stdout.write(Buffer.from(out.buffer,out.byteOffset,out.byteLength));