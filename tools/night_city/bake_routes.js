// Bake street directions once per physical doorway. Seeded leases look them up at runtime.
const fs = require('node:fs');
const model = JSON.parse(fs.readFileSync(0,'utf8'));
const clamp = (v,a,b) => Math.max(a, Math.min(b,v));
const graph=model.nodes.map(()=>[]);model.edges.forEach((e,i)=>{graph[e.a].push([e.b,i,false]);graph[e.b].push([e.a,i,true])});
function route(start,end,kind){
  if(start===end)return [];
  const count=model.nodes.length, walking=kind==='walk';
  // Phases allow a walking approach on either end of a ride. A taxi cannot
  // cut through a footway and then rejoin vehicle traffic on the far side.
  const roadDoor=n=>graph[n].some(([,i])=>model.edges[i].kind!=='foot');
  const startState=start+(walking||!roadDoor(start)?0:count),destOnFoot=!roadDoor(end);
  const dist=Array(count*3).fill(Infinity),prev=Array(count*3),done=new Set();
  dist[startState]=0;let finish=-1;
  while(true){
    let st=-1,min=Infinity;for(let i=0;i<dist.length;i++)if(!done.has(i)&&dist[i]<min){min=dist[i];st=i}
    if(st<0)break;
    const n=st%count,phase=Math.floor(st/count);if(n===end){finish=st;break}done.add(st);
    for(const [next,ei,reverse] of graph[n]){
      const e=model.edges[ei],foot=e.kind==='foot';let nextPhase=phase;
      if(!walking){
        if(!foot&&(phase===2||(e.one&&reverse)))continue;
        if(foot&&phase===1&&!destOnFoot)continue;
        nextPhase=foot?(phase===0?0:2):1;
      }
      const ns=next+nextPhase*count,cost=e.m*(foot&&!walking?3:1);
      if(min+cost<dist[ns]){dist[ns]=min+cost;prev[ns]=[st,ei,reverse]}
    }
  }
  if(finish<0)return null;const result=[];
  for(let s=finish;s!==startState;){const [p,i,r]=prev[s];result.unshift({edge:model.edges[i],pts:r?[...model.edges[i].p].reverse():model.edges[i].p,reverse:r});s=p}
  return result;
}
function arc(points){const lengths=[0];for(let i=1;i<points.length;i++)lengths.push(lengths[i-1]+Math.hypot(points[i][0]-points[i-1][0],points[i][1]-points[i-1][1]));return {points,lengths,length:lengths.at(-1)}}
function at(path,d){d=clamp(d,0,path.length);let lo=1,hi=path.lengths.length-1;while(lo<hi){const k=(lo+hi)>>1;if(path.lengths[k]<d)lo=k+1;else hi=k}
 const a=path.points[lo-1],b=path.points[lo],t=(d-path.lengths[lo-1])/(path.lengths[lo]-path.lengths[lo-1]||1);return [a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t,Math.atan2(b[1]-a[1],b[0]-a[0])]}
const bus=arc(model.bus);
// Split the published one-way circuit at surveyed stops. The walking portions
// use the same legal street graph as any other walk from a venue entrance.
function locateOn(path,p){
 let best={distance:Infinity,at:0};
 for(let i=1;i<path.points.length;i++){
  const a=path.points[i-1],b=path.points[i],dx=b[0]-a[0],dz=b[1]-a[1],l=dx*dx+dz*dz;
  const f=l?clamp(((p[0]-a[0])*dx+(p[1]-a[1])*dz)/l,0,1):0;
  const distance=Math.hypot(a[0]+f*dx-p[0],a[1]+f*dz-p[1]);
  if(distance<best.distance)best={distance,at:path.lengths[i-1]+f*Math.sqrt(l)};
 }
 return best;
}
function section(path,a,b){
 if(a>b)return section(path,b,a).reverse();
 return [at(path,a).slice(0,2),...path.points.filter((_,i)=>path.lengths[i]>a+.001&&path.lengths[i]<b-.001),at(path,b).slice(0,2)];
}
// Walking uses the public cuts between street walls. Split the adjoining road
// at each mouth, so two passages on one block connect without backtracking.
const pedestrianGraph=model.nodes.map(()=>[]),cuts=new Map();
function walkLink(a,b,pts,name){
 const m=arc(pts).length*model.metersPerUnit;
 const edge={name,kind:'foot',m};
 pedestrianGraph[a].push({to:b,edge,pts,reverse:false});
 pedestrianGraph[b].push({to:a,edge,pts:[...pts].reverse(),reverse:true});
}
const streetsForMouth=model.edges.flatMap((edge,i)=>edge.driveway||['Motel Mews','Beach Steps','Queen Gangway'].includes(edge.name)?[]:[{i,edge,path:arc(edge.p)}]);
function mouth(p){
 let nearest=null;
 for(const street of streetsForMouth){const hit=locateOn(street.path,p);if(!nearest||hit.distance<nearest.distance)nearest={...street,...hit}}
 const n=nearest,path=n.path;
 if(n.at<.02)return {node:n.edge.a,pt:path.points[0]};
 if(path.length-n.at<.02)return {node:n.edge.b,pt:path.points.at(-1)};
 if(!cuts.has(n.i))cuts.set(n.i,[]);
 const splits=cuts.get(n.i),existing=splits.find(v=>Math.abs(v.s-n.at)<.02);
 if(existing)return existing;
 const node=pedestrianGraph.length;pedestrianGraph.push([]);
 const value={s:n.at,node,pt:at(path,n.at).slice(0,2)};splits.push(value);return value;
}
for(const alley of model.alleys){
 const a=mouth(alley.path[0]),b=mouth(alley.path.at(-1));
 walkLink(a.node,b.node,[a.pt,...alley.path,b.pt],alley.block+' passage');
}
for(const [i,e] of model.edges.entries()){
 const extra=cuts.get(i);
 if(!extra){walkLink(e.a,e.b,e.p,e.name);continue}
 const path=arc(e.p),list=[{s:0,node:e.a},...extra.sort((a,b)=>a.s-b.s),{s:path.length,node:e.b}];
 for(let k=1;k<list.length;k++)walkLink(list[k-1].node,list[k].node,section(path,list[k-1].s,list[k].s),e.name);
}
const footTrees=new Map();
function walkRoute(start,end){
 if(!footTrees.has(start)){
  const n=pedestrianGraph.length,dist=new Float64Array(n).fill(Infinity),seen=new Uint8Array(n),prev=new Array(n);
  dist[start]=0;
  for(;;){let next=-1,cost=Infinity;for(let i=0;i<n;i++)if(!seen[i]&&dist[i]<cost){next=i;cost=dist[i]}
   if(next<0)break;seen[next]=1;
   for(const leg of pedestrianGraph[next])if(cost+leg.edge.m<dist[leg.to]){dist[leg.to]=cost+leg.edge.m;prev[leg.to]={from:next,leg}}
  }
  footTrees.set(start,prev);
 }
 const prev=footTrees.get(start),steps=[];
 for(let n=end;n!==start;){if(!prev[n])return null;steps.unshift(prev[n].leg);n=prev[n].from}
 return steps;
}
const stops=model.survey.bus_service.filter(([,fields])=>fields[1]==='stop').map(([g,[name]])=>{
 const p=g.coordinates;
 const segments=model.edges.filter(e=>e.name===name&&!e.driveway&&e.kind!=='foot').map(edge=>{
  const path=arc(edge.p);return {edge,path,...locateOn(path,p)};
 });
 const {edge,path,at:s}=segments.reduce((a,b)=>a.distance<=b.distance?a:b);
 const corners=[edge.a,edge.b].map(n=>({n,other:graph[n].map(([,i])=>model.edges[i]).find(e=>e.name!==name&&!e.driveway&&e.kind!=='foot')?.name}));
 const nearest=(s<path.length/2?corners:corners.reverse()).find(c=>c.other);
 return {name:nearest?name+' at '+nearest.other:name,p,s:locateOn(bus,p).at,ends:[[edge.a,section(path,0,s)],[edge.b,section(path,path.length,s)]]};
}).sort((a,b)=>a.s-b.s);
const stopCache=new Map();
function walksToStops(node){
 if(stopCache.has(node))return stopCache.get(node);
 const results=stops.map(stop=>{
  let best=null;
  for(const [n,connector] of stop.ends){
   const legs=walkRoute(node,n);if(!legs)continue;
   const pts=[...legs.flatMap(l=>l.pts.slice(0,-1)),...connector];pts[pts.length-1]=stop.p;
   const m=arc(pts).length*model.metersPerUnit;
   if(!best||m<best.m)best={pts,m};
  }
  return best;
 });stopCache.set(node,results);return results;
}
function marketBusTrip(a,b){
 const head=walksToStops(a),tail=walksToStops(b);let best=null;
 for(let i=0;i<stops.length;i++)for(let j=0;j<stops.length;j++){
  if(i===j||!head[i]||!tail[j])continue;
  const length=(stops[j].s-stops[i].s+bus.length)%bus.length;
  const cost=(head[i].m+tail[j].m)*2.8+length*model.metersPerUnit;
  if(!best||cost<best.cost)best={i,j,cost};
 }
 if(!best)return null;
 const {i,j}=best, pickup=stops[i],drop=stops[j];
 const ride=drop.s>pickup.s?section(bus,pickup.s,drop.s):[...section(bus,pickup.s,bus.length),...section(bus,0,drop.s).slice(1)];
 ride[0]=pickup.p;ride[ride.length-1]=drop.p;
 function leg(pts,kind,name){return {pts,reverse:false,edge:{kind,name,m:arc(pts).length*model.metersPerUnit}}}
 return {pickup:pickup.name,drop:drop.name,legs:[
  leg(head[i].pts,'foot','Walk to '+pickup.name),
  leg(ride,'bus','Market circuit to '+drop.name),
  leg([...tail[j].pts].reverse(),'foot','Walk from '+drop.name)
 ].filter(l=>l.edge.m>.001)};
}

const sites = Object.fromEntries([...model.leases,...model.venues].map(s=>[s.id,s]));
const segments = [], keys = new Map(), trips = {};
function segment(leg, mode) {
  const item = [leg.edge.name, mode, leg.pts.map(p=>p.map(v=>Math.round(v*100)/100))];
  const key = JSON.stringify(item);
  if (!keys.has(key)) {keys.set(key, segments.length); segments.push(item);}
  return keys.get(key);
}
for (const a of Object.values(sites)) for (const b of Object.values(sites)) {
  if (a.id===b.id) continue;
  const tripsByMode = {};
  for (const mode of ['walk','taxi','bus']) {
    const legs = mode==='bus' ? marketBusTrip(a.node,b.node)?.legs :
      mode==='walk' ? walkRoute(a.node,b.node) : route(a.node,b.node,mode);
    if (legs?.length) tripsByMode[mode] = legs.map(l=>segment(l,mode==='walk'||l.edge.kind==='foot'?'walk':mode));
  }
  trips[a.id+'/'+b.id] = tripsByMode;
}
fs.writeFileSync(process.argv[2], JSON.stringify({sites, groups:model.leaseGroups, meters:model.metersPerUnit,
  bounds:model.bounds, terrainBounds:model.terrainBounds, rail:model.rail, segments,trips}));
