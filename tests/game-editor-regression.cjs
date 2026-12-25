const assert = require('node:assert/strict');
const fs = require('node:fs');
const html = fs.readFileSync(require('node:path').join(__dirname, '..', 'index.html'), 'utf8');
const script = [...html.matchAll(/<script\b[^>]*>([\s\S]*?)<\/script>/g)];
for (const m of script) new Function(m[1]);
const source = html.slice(html.indexOf('async function requireGameMutation('), html.indexOf('\nconst OPEN_WORLD_STORAGE_ID'));
const loadSource=html.match(/^async function loadGames\(\).*$/m)[0];
function harness(old, values, options = {}) {
 let calls = [], notices = [], errors = [];
 let button = {disabled:false}, error = {};
 let uid='admin', user={id:uid}, admin=true, editGame=old, games=[], gamesLoadState='loading', accountRevision=0;
 const FormData = class {get(k){return values[k]??null} has(k){return Boolean(values[k])}};
 const form={elements:{html:{files:options.file?[options.file]:[]},zip:{files:options.zip?[options.zip]:[]},cover:{files:options.cover?[options.cover]:[]}},querySelector(s){return s==='#uploadError'?error:button}};
 const db={from(table){assert.equal(table,'games');return {
 update(row){calls.push({operation:'update',row});return {eq(key,id){assert.equal(key,'id');calls.at(-1).id=id;return {select(cols){assert.equal(cols,'id');return Promise.resolve(options.response??{data:[{id}]})}}}}},
 insert(row){calls.push({operation:'insert',row}); return Promise.resolve({data:null})},
 select(){return {order(){return Promise.resolve({data:options.list??[]})}}}
 }}};
 const must=r=>{if(r.error)throw r.error;return r.data};
 const ready=()=>true, go=()=>{}, notify=x=>notices.push(x), fail=x=>errors.push(x);
 const getPreparedCover=async()=> 'new-cover';
 const storeGameBundle=async()=>({bundle_id:'new-bundle',bundle_bytes:6000000});
 const discardGameBundle=async(id,meta)=>calls.push({operation:'discard',id,meta});
 const packageZip=async()=>'<html>ZIP</html>';
 const GAME_HTML_LIMIT=100000000, GAME_INLINE_LIMIT=5000000;
 return eval(source+'\n'+loadSource+'\n({upload,loadGames,requireGameMutation,inspect:()=>({games,calls,notices,errors,error}),form})');
}
const values={source:'keep',title:'Edited',description:'new',category:'Sport',developer:'Velden Studio',version:'2.0',visibility:'beta',mobile:true,beta_listed:true};
const old={id:'football27-mini',bundle_id:'existing-bundle',bundle_bytes:9000000,html:'original'};
async function run(){
 for(const source of ['keep','file','zip','code']){
  const h=harness(old,{...values,source});
  await h.upload({preventDefault(){},target:h.form});
  const {calls,notices,errors}=h.inspect();
  assert.equal(errors.length,0);assert.equal(calls.length,1);assert.equal(calls[0].id,old.id);
  for(const k of ['html','source_type','bundle_id','bundle_bytes','cover','owner'])assert.ok(!(k in calls[0].row),k+' must be kept');
  assert.ok(notices[0].includes('bisherige Spieldatei behalten'));
 }
 for(const [source,opts,expected] of [['file',{file:new Blob(['<html>FILE</html>'])},'<html>FILE</html>'],['zip',{zip:new Blob(['zip'])},'<html>ZIP</html>'],['code',{},'<html>CODE</html>']]){
  const h=harness(old,{...values,source,code:'<html>CODE</html>'},opts);
  await h.upload({preventDefault(){},target:h.form});let {calls,errors}=h.inspect();
  assert.equal(errors.length,0);assert.equal(calls[0].row.html,expected);assert.equal(calls[0].row.bundle_id,null);assert.equal(calls[1].operation,'discard');
 }
 const cover=harness(old,values,{cover:new Blob(['image'])});await cover.upload({preventDefault(){},target:cover.form});assert.equal(cover.inspect().calls[0].row.cover,'new-cover');
 const large=harness(old,{...values,source:'file'},{file:new Blob(['x'.repeat(6000000)])});await large.upload({preventDefault(){},target:large.form});assert.equal(large.inspect().calls[0].row.bundle_id,'new-bundle');assert.equal(large.inspect().calls[1].operation,'discard');
 const newGame=harness(null,{...values,source:'code',code:'<html>NEW</html>'});await newGame.upload({preventDefault(){},target:newGame.form});assert.equal(newGame.inspect().calls[0].operation,'insert');assert.equal(newGame.inspect().calls[0].row.owner,'admin');
 for(const response of [{data:[]},{data:[{id:'other'}]},{error:new Error('denied')}]){
  const h=harness(old,values,{response});await h.upload({preventDefault(){},target:h.form});assert.equal(h.inspect().errors.length,1);assert.equal(h.inspect().notices.length,0);
 }
 const list=harness(null,values,{list:[{id:'football27-mini',is_public:true}]});await list.loadGames();assert.deepEqual(list.inspect().games.map(g=>g.id),['football27-mini']);
 const empty=harness(null,values);await empty.loadGames();assert.deepEqual(empty.inspect().games,[]);
 console.log('Game editor regression: all checks passed');
}
run().catch(e=>{console.error(e);process.exitCode=1});
