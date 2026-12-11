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
