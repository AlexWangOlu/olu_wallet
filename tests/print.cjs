const test = require('node:test');
const assert = require('node:assert/strict');
const jpeg = require('jpeg-js');
const {PNG} = require('pngjs');
const handlers = {}; global.exports = (key,fn)=>handlers[key]=fn;
require('../studio/server/print.js');
test('headshot: encoded server print, bounded input and exact dimensions',()=>{
  const input=(size)=>'data:image/jpeg;base64,'+jpeg.encode({width:size,height:size,data:Buffer.alloc(size*size*4,172)},90).data.toString('base64');
  const res=handlers.headPrint(input(192));assert.match(res,/^data:image\/jpeg;base64,/);
  assert.equal(jpeg.decode(Buffer.from(res.split(',')[1],'base64')).height,192);
  for(const bad of [input(128),'data:image/jpeg;base64,A'.repeat(9000),'https://example.org/a.jpg',null]) assert.equal(handlers.headPrint(bad),null);
});
test('full booth: 512px input to bounded 384px print',()=>{
  const img=new PNG({width:512,height:512});img.data.fill(185);
  const uri=handlers.studioPrint('data:image/png;base64,'+PNG.sync.write(img).toString('base64'));
  assert.ok(uri.length<=70000);assert.equal(jpeg.decode(Buffer.from(uri.split(',')[1],'base64')).width,384);
});
