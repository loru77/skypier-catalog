(()=>{
  const full=__RACE__;
  if(document.readyState!=='complete')return 'loading';
  if(document.title!=='RAT NICK 3'||typeof RankedRules!=='object'||RankedRules.VERSION!=='7.1.1'||RankedRules.GAME!=='rat-race')return 'FAIL game identity';
  if(document.getElementById('boot').textContent.includes('Не удалось'))return 'FAIL boot';
  if(document.getElementById('ui').hidden)return 'building scene';
  const display=world.renderer,canvas=display.domElement,cpu=!!display.software;
  if((!cpu&&display.getContext().isContextLost())||!canvas.width||!canvas.height)return 'FAIL graphics';
  if(!display.info.render.calls)return 'preparing first draw';
  const frame=display.info.render.frame;
  const mode=cpu?'WASM 3D':'WebGL';
  function sample(){
    const c=document.createElement('canvas');
    c.width=36;c.height=20;
    const g=c.getContext('2d');
    g.drawImage(canvas,0,0,c.width,c.height);
    const raw=new Uint32Array(g.getImageData(0,0,c.width,c.height).data.buffer);
    return new Set(raw).size>18?raw.join('.'):null
  }
  if(!window.raceCheck){
    if(state!=='menu'||!distributionOptions.package||$('channel').value||$('skyOpen').hidden)return 'FAIL public profile';
    if(cpu&&!sample())return 'FAIL blank menu';
    if(!full)return 'PASS WebKit RAT NICK 3 '+mode+' '+canvas.width+'x'+canvas.height;
    window.raceCheck={start:performance.now(),frame,last:frame,seen:0,colors:new Set(),failures:[]};
    addEventListener('error',e=>raceCheck.failures.push(String(e.message)));
    addEventListener('unhandledrejection',e=>raceCheck.failures.push(String(e.reason)));
    Object.assign(settings,{duration:30,testSize:24,music:0,sounds:0,muted:true});
    $('demo').click();
    if(state!=='launch'||race.count!==24||!race.missed||race.activeCount!==23)return 'FAIL launch';
    return 'shore '+mode;
  }
  const q=window.raceCheck;
  if(q.failures.length)return 'FAIL script '+q.failures[0].slice(0,200);
  if(state==='race'&&q.last<frame){
    q.last=frame;q.seen++;
    if(cpu){const s=sample();if(s)q.colors.add(s)}
  }
  if(state!=='result')return state;
  if(q.seen<12||frame-q.frame<60||(cpu&&q.colors.size<12))return 'FAIL insufficient animation '+q.seen+' '+q.colors.size;
  if(!race.first||race.first!==race.finish[0]||race.first===race.missed||race.first.hp<1)return 'FAIL finish';
  return 'PASS full race, 24 players, one missed book, single winner, '+mode+', '+(frame-q.frame)+' frames, '+q.colors.size+' varied CPU samples, '+((performance.now()-q.start)/1000).toFixed(2)+'s'
})()
