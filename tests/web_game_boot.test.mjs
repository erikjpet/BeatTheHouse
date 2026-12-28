import assert from "node:assert/strict";
import test from "node:test";
import vm from "node:vm";
import {startWebGame} from "../tools/web_game_boot.mjs";

test("a reload reserves the title heap and releases the pack only when leaving", async () => {
  const heap = 64 * 1024 * 1024;
  const events = [];
  let pack, onHide;
  const runtime = {
    HEAPU8: {byteLength: heap / 2},
    _emscripten_resize_heap(bytes) {
      assert.equal(bytes, heap);
      this.HEAPU8.byteLength = bytes;
      events.push("reserve");
      return true;
    },
    FS: {writeFile(name, bytes, options) {
      assert.equal(name, "game.pck");
      assert.equal(options.canOwn, true);
      assert.deepEqual(Array.from(bytes), [4, 2]);
      pack = bytes;
    }},
    ctx: {getExtension: () => ({loseContext: () => events.push("release")})}
  };
  const engine = {
    config: {executable: "game", fileSizes: {"game.pck": 2}},
    rtenv: runtime,
    init: async () => events.push("init"),
    start: async () => events.push("start")
  };
  const globals = {
    location: {pathname: "/game/"},
    performance: {getEntriesByType: () => [{type: "reload"}]},
    fetch: async () => new Response(new Uint8Array([4, 2])),
    window: {addEventListener: (_, fn) => { onHide = fn; }, removeEventListener() {}},
    sessionStorage: {getItem: () => String(heap), setItem: (_, value) => assert.equal(Number(value), heap)},
    structuredClone
  };
  await vm.runInNewContext("(" + startWebGame.toString() + ")", globals).call(engine, "game.pck");
  assert.deepEqual(events, ["init", "reserve", "start"]);
  onHide({persisted: true});
  assert.equal(pack.byteLength, 2);
  onHide({persisted: false});
  assert.equal(pack.byteLength, 0);
  assert.equal(events.at(-1), "release");
});

test("a lost graphics context offers one player-controlled reload", async () => {
  const canvas = new EventTarget();
  const page = new EventTarget();
  let prompts = 0, reloads = 0, button;
  const document = {
    body: {append() {}},
    createElement(tag) {
      const node = Object.assign(new EventTarget(), {
        style: {}, setAttribute() {}, append() {}, showModal() { prompts++; }
      });
      if (tag === "button") button = node;
      return node;
    }
  };
  const engine = {
    config: {executable: "game", fileSizes: {}},
    rtenv: {FS: {writeFile() {}}, HEAPU8: new Uint8Array(), ctx: {canvas, getExtension: () => null}},
    init: async () => {}, start: async () => {}
  };
  const globals = {
    window: page, document, location: {pathname: "/game/", reload() { reloads++; }},
    performance: {getEntriesByType: () => []}, fetch: async () => new Response("pack")
  };
  await vm.runInNewContext("(" + startWebGame.toString() + ")", globals).call(engine, "game.pck");
  page.dispatchEvent(Object.assign(new Event("pagehide"), {persisted: true}));
  canvas.dispatchEvent(new Event("webglcontextlost"));
  canvas.dispatchEvent(new Event("webglcontextlost"));
  assert.equal(prompts, 1);
  assert.equal(reloads, 0);
  button.dispatchEvent(new Event("click"));
  assert.equal(reloads, 1);
});
