// Node 24+. Run from project root with the uncompressed food database path.
const fs = require('node:fs');
const z = require('node:zlib');
const {DatabaseSync} = require('node:sqlite');
const assert = require('node:assert/strict');
const db = new DatabaseSync(process.argv[2], {readOnly:true});
const dir = 'assets/food_index_json';
fs.mkdirSync(dir,{recursive:true});
const tables = ['meta','countries','foods','food_micros'];
let bytes=0, packed=0;
for(const table of tables){
  const query = db.prepare('SELECT * FROM '+table+' ORDER BY rowid');
  query.setReturnArrays(true);
  let batch=[], count=0, part=0;
  function flush(){
    if(!batch.length) return;
    const file=dir+'/'+table+'-'+(part++)+'.json.gz';
    const raw=Buffer.from(JSON.stringify(batch));
    fs.writeFileSync(file,z.gzipSync(raw,{level:9}));
    const disk=fs.readFileSync(file);
    assert.deepStrictEqual(JSON.parse(z.gunzipSync(disk)),batch);
    bytes+=raw.length;
    packed+=disk.length;
    batch=[];
  }
  for(const row of query.iterate()){
    batch.push(row);
    count++;
    if(batch.length===50000) flush();
  }
  flush();
  assert.equal(count,db.prepare('SELECT count(*) n FROM '+table).get().n);
  console.log(table,count,part,bytes,packed);
}
db.close();
