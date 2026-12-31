const fs = require('node:fs');
const sleep = ms => new Promise(r => setTimeout(r, ms));
(async () => {
  const targets = await (await fetch('http://127.0.0.1:9223/json')).json();
  const target = targets.find(t => t.type === 'page');
  const ws = new WebSocket(target.webSocketDebuggerUrl);
  await new Promise(r => ws.addEventListener('open', r, {once:true}));
  let next = 0;
  const pending = new Map();
  const errors = [], failed = [], external = new Set();
  ws.addEventListener('message', event => {
    const msg = JSON.parse(event.data);
    if (msg.id) {
      const p = pending.get(msg.id);
      if (p) { pending.delete(msg.id); msg.error ? p.reject(new Error(JSON.stringify(msg.error))) : p.resolve(msg.result); }
    }
    if (msg.method === 'Runtime.exceptionThrown') errors.push(msg.params.exceptionDetails.text + ': ' + (msg.params.exceptionDetails.exception?.description || ''));
    if (msg.method === 'Network.loadingFailed') failed.push(msg.params.errorText);
    if (msg.method === 'Network.requestWillBeSent') {
      const url = msg.params.request.url;
      if (url.startsWith('http') && !url.startsWith('http://127.0.0.1:8765')) external.add(url);
    }
  });
  const send = (method, params={}) => new Promise((resolve,reject) => {
    const id = ++next; pending.set(id,{resolve,reject}); ws.send(JSON.stringify({id,method,params}));
  });
  const evaluate = async expression => (await send('Runtime.evaluate', {expression, returnByValue:true})).result.value;
  await send('Runtime.enable'); await send('Network.enable'); await send('Page.enable');
  await send('Emulation.setDeviceMetricsOverride', {width:Number(process.env.VIEWPORT_WIDTH || 1280),height:915,deviceScaleFactor:1,mobile:false});
  const start = Date.now();
  await send('Page.navigate', {url:'http://127.0.0.1:8765/'});
  let ready = false;
  for (let i=0;i<150;i++) {
    await sleep(200);
    ready = await evaluate("!document.getElementById('startup') && !!document.querySelector('flt-view,flt-glass-pane')");
    if (ready) break;
  }
  console.log('Startup:', JSON.stringify({ready,elapsedMs:Date.now()-start,errors,failed,external:[...external]}));
  await evaluate(`(() => { function find(root) { const p=root.querySelector('flt-semantics-placeholder'); if(p){p.click(); return true;} for(const el of root.querySelectorAll('*')) if(el.shadowRoot && find(el.shadowRoot)) return true; return false;} return find(document); })()`);
  await sleep(600);
  const names = async () => (await send('Accessibility.getFullAXTree')).nodes;
  let tree = await names();
  console.log('Visible controls:', JSON.stringify(tree.filter(n=>n.role?.value==='button').map(n=>n.name?.value)));
  async function clickName(needle) {
    const tree = await names();
    const node = tree.find(n=>n.role?.value==='button' && n.name?.value.includes(needle));
    if (!node) throw new Error('Button missing: '+needle);
    await send('DOM.scrollIntoViewIfNeeded', {backendNodeId:node.backendDOMNodeId});
    const {model} = await send('DOM.getBoxModel', {backendNodeId:node.backendDOMNodeId});
    const q=model.content; const x=(q[0]+q[2]+q[4]+q[6])/4, y=(q[1]+q[3]+q[5]+q[7])/4;
    await send('Input.dispatchMouseEvent', {type:'mousePressed',x,y,button:'left',clickCount:1});
    await send('Input.dispatchMouseEvent', {type:'mouseReleased',x,y,button:'left',clickCount:1});
    await sleep(700);
  }
  await clickName('Let’s play');
  await clickName('Play Now');
  const gameTree = await names();
  const gameReady = gameTree.some(n=>n.name?.value.includes('Roll sticks'));
  console.log('Game opened:', gameReady);
  if (!gameReady) throw new Error('Game controls did not appear');
  await clickName('Roll sticks');
  await sleep(1600);
  const rolled = await names();
  if (rolled.some(n => n.role?.value === 'button' && n.name?.value.includes('Skip'))) {
    throw new Error('A manual Skip control is still present');
  }
  if (!rolled.some(n => n.name?.value.includes('Current turn.'))) {
    throw new Error('Player identity is missing from the coloured homes');
  }
  if (rolled.some(n => n.name?.value.includes('No legal move'))) {
    await sleep(1800);
    console.log('Unusable roll advanced automatically');
  }
  const shot = await send('Page.captureScreenshot', {format:'png'});
  fs.writeFileSync(`docs/captures/browser_gameplay_${process.env.VIEWPORT_WIDTH || '1280'}.png`, Buffer.from(shot.data,'base64'));
  console.log('Roll completed; runtime errors:', JSON.stringify(errors));
  if (errors.length) throw new Error(errors.join('\n'));
  ws.close();
})().catch(e=>{ console.error(e.stack); process.exit(1); });
