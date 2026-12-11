// Bake street directions once per physical doorway. Seeded leases look them up at runtime.
const fs = require('node:fs');
const model = JSON.parse(fs.readFileSync(0,'utf8'));
const clamp = (v,a,b) => Math.max(a, Math.min(b,v));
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
// Use the same centerline cuts for driving, walking and stop access. A bus stop
// on the same block as a passage is reachable without walking to an end first.
const roads = model.edges.map((edge, i) => ({edge, i, path:arc(edge.p), cuts:[]}));
const nodes = model.nodes.slice();
const foot = nodes.map(() => []);
const cars = nodes.map(() => []);
const passengerAccess = new Set(model.edges.filter(e=>e.kind==='foot').flatMap(e=>[e.a,e.b]));
const publicRoads = roads.filter(({edge}) => !edge.driveway &&
  !['Motel Mews','Beach Steps','Queen Gangway'].includes(edge.name));

function insertCut(road, distance, existingNode) {
  const {edge, path, cuts} = road;
  if (distance < .001) return edge.a;
  if (path.length-distance < .001) return edge.b;
  const match = cuts.find(cut => Math.abs(cut.s-distance) < .001);
  if (match) return match.node;
  const node = existingNode ?? nodes.length;
  if (existingNode === undefined) {
    nodes.push(at(path,distance).slice(0,2)); foot.push([]); cars.push([]);
  }
  cuts.push({node, s:distance});
  return node;
}
function nearestRoad(point, candidates) {
  let best;
  for (const road of candidates) {
    const hit = locateOn(road.path,point);
    if (!best || hit.distance < best.distance) best = {road,...hit};
  }
  return best;
}
// Survey rounding left the end of Canal Road just short of Floodgate Road.
// Weld only street terminals lying on another public centerline, never flyovers.
const incidents = model.nodes.map(() => []);
for (const road of publicRoads) {
  incidents[road.edge.a].push(road); incidents[road.edge.b].push(road);
}
for (const [node, touching] of incidents.entries()) {
  if (touching.length !== 1) continue;
  const near = nearestRoad(nodes[node], publicRoads.filter(r => r.edge.name !== touching[0].edge.name));
  if (near && near.distance < .10) insertCut(near.road,near.at,node);
}
function link(graph,a,b,points,name,kind) {
  const pts = points.filter((p,i) => !i || Math.hypot(p[0]-points[i-1][0],p[1]-points[i-1][1])>.00001);
  if (a===b || pts.length<2) return;
  graph[a].push({to:b,pts,edge:{name,kind,m:arc(pts).length*model.metersPerUnit}});
}
for (const alley of model.alleys) {
  const mouths = [alley.path[0],alley.path.at(-1)].map(p => {
    const hit = nearestRoad(p,publicRoads); return insertCut(hit.road,hit.at);
  });
  const [a,b] = mouths, pts = [nodes[a],...alley.path,nodes[b]];
  link(foot,a,b,pts,alley.block+' passage','foot');
  link(foot,b,a,pts.slice().reverse(),alley.block+' passage','foot');
}
const stops = model.survey.bus_service.filter(([,fields])=>fields[1]==='stop').map(([g,[name]])=>{
  const point = g.coordinates;
  const hit = nearestRoad(point,publicRoads.filter(r=>r.edge.name===name));
  const {edge,path} = hit.road;
  const ends = hit.at < path.length/2 ? [edge.a,edge.b] : [edge.b,edge.a];
  const cross = ends.flatMap(n=>incidents[n]).find(r=>r.edge.name!==name && r.edge.kind!=='foot');
  return {name:cross?name+' at '+cross.edge.name:name, node:insertCut(hit.road,hit.at), p:point, s:locateOn(bus,point).at};
}).sort((a,b)=>a.s-b.s);
// A local bus can also take passengers at a venue's public frontage or the
// street end of a footpath. The driveway and the gangway remain walking legs.
const stopNodes = new Map(stops.map(stop => [stop.node, stop]));
const frontageNodes = new Set(model.edges.filter(e => e.driveway).flatMap(e => [e.a,e.b]));
for (const [node, touching] of incidents.entries()) {
  if (stopNodes.has(node) || !(frontageNodes.has(node) || passengerAccess.has(node))) continue;
  const street = touching.find(({edge}) => edge.kind !== 'foot');
  if (!street) continue;
  const stop = {name:street.edge.name+' request stop', node, p:nodes[node]};
  stops.push(stop);
  stopNodes.set(node, stop);
}
for (const {edge,path,cuts} of roads) {
  const splits=[{s:0,node:edge.a},...cuts.sort((a,b)=>a.s-b.s),{s:path.length,node:edge.b}];
  for (let i=1;i<splits.length;i++) {
    const a=splits[i-1], b=splits[i], pts=section(path,a.s,b.s);
    pts[0]=nodes[a.node]; pts[pts.length-1]=nodes[b.node];
    const back=pts.slice().reverse();
    link(foot,a.node,b.node,pts,edge.name,'foot'); link(foot,b.node,a.node,back,edge.name,'foot');
    if (edge.kind!=='foot') {
      link(cars,a.node,b.node,pts,edge.name,edge.kind);
      if (!edge.one) link(cars,b.node,a.node,back,edge.name,edge.kind);
    }
  }
}

// Trees are reused across all destinations. On equal-distance alternatives
// prefer fewer turns, with the same treatment for left and right. Arrival
// via a different oriented edge is a different state at the same junction.
function routeTree(graph,start, depart=null, arrive=null) {
  const heap=[], best=new Map(), destinations=new Map();
  const better=(a,b)=>a.cost<b.cost || (a.cost===b.cost && a.turns<b.turns);
  function push(row) {
    let i=heap.length; heap.push(row);
    while(i>0) {
      const p=(i-1)>>1; if (!better(row,heap[p])) break;
      heap[i]=heap[p]; i=p;
    }
    heap[i]=row;
  }
  function pop() {
    const first=heap[0], last=heap.pop();
    if (heap.length) {
      let i=0;
      while(i*2+1<heap.length) {
        let child=i*2+1;
        if (child+1<heap.length && better(heap[child+1],heap[child])) child++;
        if (!better(heap[child],last)) break;
        heap[i]=heap[child]; i=child;
      }
      heap[i]=last;
    }
    return first;
  }
  const origin={node:start,cost:0,turns:0};
  push(origin);
  while (heap.length) {
    const here=pop();
    if (here.leg && best.get(here.leg)!==here) continue;
    if (!destinations.has(here.node) && (!here.leg || !arrive || arrive(here.node,here.leg))) destinations.set(here.node,here);
    for (const leg of graph[here.node]) {
      if (leg.to===here.prev?.node || (!here.leg && depart && !depart(leg))) continue;
      let turns=here.turns;
      if (here.leg) {
        const p=here.leg.pts.at(-2), q=leg.pts[0], r=leg.pts[1];
        const u=Math.atan2(q[1]-p[1],q[0]-p[0]),v=Math.atan2(r[1]-q[1],r[0]-q[0]);
        if (Math.cos(v-u)<Math.cos(Math.PI/6)) turns++;
      }
      const row={node:leg.to,cost:here.cost+Math.round(leg.edge.m*1000),turns,prev:here,leg};
      if (!best.has(leg) || better(row,best.get(leg))) {best.set(leg,row);push(row);}
    }
  }
  return destinations;
}
function steps(arrival) {
  const legs=[];
  for (let row=arrival;row?.leg;row=row.prev) legs.push(row.leg);
  return legs.reverse();
}
const walks=new Map(),drives=new Map();
function tree(cache,graph,node) {
  if (!cache.has(node)) cache.set(node,routeTree(graph,node));
  return cache.get(node);
}
const curbCache=new Map(), CURB_WALK_METRES=48;
function curbs(site) {
  if (curbCache.has(site)) return curbCache.get(site);
  const choices=[];
  for (const [node,access] of tree(walks,foot,site)) {
    // Pickups and drop-offs use actual street junctions or this venue's door.
    if (!cars[node].length || (node!==site && !passengerAccess.has(node) && !(incidents[node]?.length>=2))) continue;
    choices.push({node,access});
  }
  const nearest=Math.min(...choices.map(c=>c.access.cost));
  const nearby=choices.filter(c=>c.access.cost<=nearest+CURB_WALK_METRES*1000);
  curbCache.set(site,nearby); return nearby;
}
function reverseWalk(access) {
  return steps(access).reverse().map(leg=>({...leg,pts:leg.pts.slice().reverse()}));
}
function cabTrip(a,b) {
  // An adjoining room or gangway can be reached entirely on its own footway.
  const direct=steps(tree(walks,foot,a).get(b));
  if (direct.length && direct.every(l=>['Motel Mews','Beach Steps','Queen Gangway','Quayside Walk'].includes(l.edge.name))) return direct;
  let best;
  for (const head of curbs(a)) {
    const rides=tree(drives,cars,head.node);
    for (const tail of curbs(b)) {
      const ride=rides.get(tail.node);
      if (!ride?.leg) continue;
      const walk=head.access.cost+tail.access.cost;
      const cost=ride.cost+walk;
      if (!best || cost<best.cost || (cost===best.cost && walk<best.walk)) best={head,tail,ride,walk,cost};
    }
  }
  if (!best) return null;
  return [...steps(best.head.access),...steps(best.ride),...reverseWalk(best.tail.access)];
}
const stopCache=new Map();
function walksToStops(node) {
  if (stopCache.has(node)) return stopCache.get(node);
  const routes=tree(walks,foot,node);
  const choices=stops.map((stop,index)=>{
    const arrival=routes.get(stop.node);
    if (!arrival) return null;
    const pts=[...steps(arrival).flatMap(leg=>leg.pts.slice(0,-1)),nodes[stop.node]];
    if (Math.hypot(stop.p[0]-pts.at(-1)[0],stop.p[1]-pts.at(-1)[1])>.001) pts.push(stop.p);
    return {index,stop,pts,m:arc(pts).length*model.metersPerUnit};
  }).filter(Boolean);
  // Scheduled shelters are always available. Request stops serve their own
  // neighborhood, including venues reached by a footpath from the street.
  const localLimit=Math.min(...choices.map(choice=>choice.m))+CURB_WALK_METRES;
  const eligible=choices.filter(choice=>choice.stop.s!==undefined || choice.m<=localLimit);
  stopCache.set(node,eligible);
  return eligible;
}
// A limited-stop bus may turn onto a connecting street. Keep the published
// loop as an option and board and alight on the side with the actual shelter.
function followsCurb(stop,points,entering) {
  if (stop.s === undefined) return true;
  const a=entering?points.at(-2):points[0], b=entering?points.at(-1):points[1];
  const bearing=at(bus,stop.s)[2];
  return (b[0]-a[0])*Math.cos(bearing)+(b[1]-a[1])*Math.sin(bearing)>0;
}
const stopServices=stops.map(pickup=>{
  const express=routeTree(cars,pickup.node,leg=>followsCurb(pickup,leg.pts,false),
    (n,leg)=>!stopNodes.has(n)||followsCurb(stopNodes.get(n),leg.pts,true));
  return stops.map(drop=>{
    if (pickup.node === drop.node) return null;
    const ride=express.get(drop.node);
    const direct=ride ? {cost:ride.cost/1000, legs:steps(ride)} : null;
    if (pickup.s === undefined || drop.s === undefined) return direct;
    const loopLength=(drop.s-pickup.s+bus.length)%bus.length;
    const loopCost=loopLength*model.metersPerUnit;
    if (direct && direct.cost<=loopCost) return direct;
    const pts=drop.s>pickup.s?section(bus,pickup.s,drop.s):[...section(bus,pickup.s,bus.length),...section(bus,0,drop.s).slice(1)];
    pts[0]=pickup.p;pts[pts.length-1]=drop.p;
    return {cost:loopCost,legs:[{pts,edge:{kind:'bus',name:'Market circuit to '+drop.name,m:loopCost}}]};
  });
});
function marketBusTrip(a,b) {
  let best;
  for (const head of walksToStops(a)) {
    for (const tail of walksToStops(b)) {
      const ride=stopServices[head.index][tail.index];
      if (!ride) continue;
      const walk=head.m+tail.m;
      const cost=Math.round((walk+ride.cost)*1000);
      if (!best || cost<best.cost || (cost===best.cost && walk<best.walk)) {
        best={head,tail,ride,cost,walk};
      }
    }
  }
  if (!best) return null;
  const {head,tail,ride}=best;
  return [
    {pts:head.pts,edge:{kind:'foot',name:'Walk to '+head.stop.name,m:head.m}},
    ...ride.legs,
    {pts:tail.pts.slice().reverse(),edge:{kind:'foot',name:'Walk from '+tail.stop.name,m:tail.m}}
  ].filter(leg=>leg.edge.m>.001);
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
    const legs = mode==='bus' ? marketBusTrip(a.node,b.node) :
      mode==='walk' ? steps(tree(walks,foot,a.node).get(b.node)) : cabTrip(a.node,b.node);
    if (legs?.length) tripsByMode[mode] = legs.map(l=>segment(l,mode==='walk'||l.edge.kind==='foot'?'walk':mode));
  }
  trips[a.id+'/'+b.id] = tripsByMode;
}
fs.writeFileSync(process.argv[2], JSON.stringify({sites, groups:model.leaseGroups, meters:model.metersPerUnit,
  bounds:model.bounds, terrainBounds:model.terrainBounds, rail:model.rail, segments,trips}));
