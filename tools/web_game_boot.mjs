// Inlined into the pinned Godot release loader at export time.
export async function startWebGame(pack) {
  const config = this.config;
  const size = config.fileSizes[pack];
  const wasmSize = config.fileSizes[config.executable + ".wasm"] || 0;
  const progress = config.onProgress;
  const total = size + wasmSize;
  const bytes = Number.isSafeInteger(size) && size > 0 ? new Uint8Array(size) : null;

  async function download() {
    const response = await fetch(pack);
    if (!response.ok) throw new Error(`Game download failed (HTTP ${response.status}).`);
    if (!bytes) return new Uint8Array(await response.arrayBuffer());
    const reader = response.body.getReader();
    let offset = 0;
    try {
      for (;;) {
        const chunk = await reader.read();
        if (chunk.done) break;
        if (chunk.value.length > size - offset) throw new Error("Game download exceeds its published size.");
        bytes.set(chunk.value, offset);
        offset += chunk.value.length;
        if (progress) progress(offset, total);
      }
      if (offset !== size) throw new Error("Game download was incomplete.");
      return bytes;
    } catch (error) {
      await reader.cancel().catch(() => {});
      throw error;
    } finally {
      reader.releaseLock();
    }
  }

  let data;
  for (let attempt = 1; ; attempt++) {
    try {
      data = await download();
      break;
    } catch (error) {
      if (attempt === 4) throw error;
      await new Promise(resolve => setTimeout(resolve, 1000));
    }
  }

  if (bytes && progress) config.onProgress = loaded => progress(size + Math.min(loaded, wasmSize), total);
  try {
    await this.init(config.executable);
  } finally {
    config.onProgress = progress;
  }

  const runtime = this.rtenv;
  const heapKey = "bth.titleHeap:" + location.pathname + ":" + size;
  const reload = performance.getEntriesByType("navigation")[0]?.type === "reload";
  if (reload) {
    let previous = 0;
    try { previous = Number(sessionStorage.getItem(heapKey)); } catch {}
    // Reserve the last successful title's working set before the renderer starts
    // allocating again. The normal growing heap handles a stale or missing hint.
    if (Number.isSafeInteger(previous) && previous > runtime.HEAPU8.byteLength && previous <= 512 * 1024 * 1024) {
      if (!runtime._emscripten_resize_heap(previous)) {
        await new Promise(resolve => setTimeout(resolve, 250));
        runtime._emscripten_resize_heap(previous);
      }
    }
  }
  // MEMFS can take ownership because the downloaded file never aliases Wasm memory.
  runtime.FS.writeFile(pack, data, {canOwn: true});
  await this.start();
  try { sessionStorage.setItem(heapKey, String(runtime.HEAPU8.byteLength)); } catch {}
  const gl = runtime.ctx || config.canvas?.getContext("webgl2");
  const loseContext = gl?.getExtension("WEBGL_lose_context");
  // Install after the game's save hook. A page kept for Back/Forward must stay usable.
  window.addEventListener("pagehide", function releaseGame(event) {
    if (event.persisted) return;
    window.removeEventListener("pagehide", releaseGame);
    loseContext?.loseContext();
    if (typeof data.buffer.transfer === "function") data.buffer.transfer(0);
    else if (typeof structuredClone === "function") structuredClone(data.buffer, {transfer: [data.buffer]});
  });
}

export function patchWebStartup(source) {
  function replaceOnce(before, after) {
    if (source.split(before).length !== 2) throw new Error("Unexpected Godot Web startup source: " + before.slice(0, 64));
    source = source.replace(before, () => after);
  }
  // WebGL availability is decided by Godot creating and making the actual game
  // context current. Its error path reports disabled or unsupported hardware.
  replaceOnce("if (!Features.isWebGLAvailable(2))", 'if (typeof WebGL2RenderingContext === "undefined")');
  replaceOnce('return!!document.createElement("canvas").getContext(p_version===2?"webgl2":"webgl")',
    'return p_version===2?typeof WebGL2RenderingContext!=="undefined":typeof WebGLRenderingContext!=="undefined"');
  const stockStart = [
    "return Promise.all([", "\tthis.init(exe),", "\tthis.preloadFile(pack, pack),",
    "]).then(function () {", "\treturn me.start.apply(me);", "});"
  ].join("\n\t\t\t\t");
  replaceOnce(stockStart, "return (" + startWebGame.toString().replace(/\r\n/g, "\n") + ").call(me, pack);");
  // Forward transport and initialization failures to the stock HTML error screen.
  replaceOnce("onloadprogress(reader, controller).then(", "return onloadprogress(reader, controller).then(");
  replaceOnce("Godot(me.config.getModuleConfig(loadPath, cloned)).then(", "return Godot(me.config.getModuleConfig(loadPath, cloned)).then(");
  replaceOnce("module['initFS'](paths).then(", "return module['initFS'](paths).then(");
  replaceOnce("resolve();\n\t\t\t\t\t\t\t\t});\n\t\t\t\t\t\t\t});\n\t\t\t\t\t\t});",
    "resolve();\n\t\t\t\t\t\t\t\t});\n\t\t\t\t\t\t\t});\n\t\t\t\t\t\t}).catch(reject);");
  return source;
}
