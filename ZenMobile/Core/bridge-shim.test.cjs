const vm=require('node:vm'), assert=require('node:assert/strict');
const script=require('node:fs').readFileSync(require('node:path').join(__dirname,'../Sources/JavaScriptBridge.swift'),'utf8').split('"""')[1];
async function test(){
  let calls=[];
  let window={webkit:{messageHandlers:{zenMobile:{postMessage:(o)=>{calls.push(o);return Promise.resolve({ok:true})}}}}};window.top=window;
  const context={window,location:{origin:'https://zenstudio.collectivemindsstore.com'},setTimeout,clearTimeout,Promise,navigator:{}};
  vm.runInNewContext(script,context);
  assert.equal(typeof window.ZenMobile.ping,'function'); await window.ZenMobile.ping();
  assert.equal(calls[0].method,'ping'); assert.equal(calls[0].version,1); assert.equal(context.navigator.hid,undefined); assert.equal(context.navigator.usb,undefined);
  let external={webkit:window.webkit};external.top=external;
  vm.runInNewContext(script,{...context,window:external,location:{origin:'https://example.com'}});
  assert.equal(external.ZenMobile,undefined);
  let iframe={webkit:window.webkit,top:window};
  vm.runInNewContext(script,{...context,window:iframe});
  assert.equal(iframe.ZenMobile,undefined);
  console.log('PASS: injected bridge origin, main-frame checks, and no fake browser APIs');
}test().catch(e=>{console.error(e);process.exit(1)})
