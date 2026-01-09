// app/plugins/framing.js
export function installFraming(engine) {
  // Estado de framing (igual que en tu index)
  const state = {
    framing: {
      target: { x0: 0.20, y0: 0.28, x1: 0.80, y1: 0.75 },
      alignX: 0.5, alignY: 0.5,
      margin: 0.04,
      zoom: 1.0,
      offsetXRel: 0.0, offsetYRel: 0.0,
      offsetXPx: 0, offsetYPx: 0,
      mode: "cover",
    },
    baseW: 0,
    baseH: 0,
    resizeAttached: false,
  };

  function computeBase() {
    if (!engine.model) return;
    const b = engine.model.getBounds();
    state.baseW = b.width;
    state.baseH = b.height;
  }

  function fit() {
    const { model, PIXI } = engine;
    if (!model || !state.baseW || !state.baseH) return;

    const w = window.innerWidth, h = window.innerHeight;
    const f = state.framing;
    const m = f.margin ?? 0;
    const tv = f.target;

    const boxW = state.baseW * Math.max(0.001, tv.x1 - tv.x0);
    const boxH = state.baseH * Math.max(0.001, tv.y1 - tv.y0);

    const scaleX = (w * (1 - m * 2)) / boxW;
    const scaleY = (h * (1 - m * 2)) / boxH;
    const baseScale = (f.mode === "contain") ? Math.min(scaleX, scaleY) : Math.max(scaleX, scaleY);
    const s = baseScale * (f.zoom ?? 1.0);

    const ax = tv.x0 + (tv.x1 - tv.x0) / 2;
    const ay = tv.y0 + (tv.y1 - tv.y0) / 2;
    model.anchor.set(ax, ay);
    model.scale.set(s);

    const alignX = f.alignX ?? 0.5;
    const alignY = f.alignY ?? 0.5;
    const x = w * alignX + (f.offsetXRel ?? 0) * w + (f.offsetXPx ?? 0);
    const y = h * alignY + (f.offsetYRel ?? 0) * h + (f.offsetYPx ?? 0);
    model.position.set(x, y);
  }

  // Hook: tras primer frame, calculamos base y fiteamos; y enganchamos resize.
  engine.addPostUpdate(() => {
    if (!state.baseW || !state.baseH) {
      computeBase();
      fit();
      if (!state.resizeAttached) {
        window.addEventListener('resize', fit);
        state.resizeAttached = true;
      }
    }
  }, 1);

  // === API pública (mantiene compatibilidad con tu Flutter) ===
  const api = engine.api;

  api.setFramingConfig = (cfg) => {
    const f = state.framing;
    state.framing = {
      ...f,
      ...cfg,
      target: { ...f.target, ...(cfg?.target || {}) },
    };
    fit();
  };

  api.setFramingPreset = (name) => {
    const f = state.framing;
    if (name === 'waist') {
      state.framing = {
        ...f,
        target: { x0: 0.20, y0: 0.28, x1: 0.80, y1: 0.75 },
        zoom: 1.0, mode: 'cover', alignX: 0.5, alignY: 0.5,
        offsetXRel: 0, offsetYRel: 0, offsetXPx: 0, offsetYPx: 0,
      };
    } else if (name === 'bust') {
      state.framing = {
        ...f,
        target: { x0: 0.20, y0: 0.36, x1: 0.80, y1: 0.86 },
        zoom: 1.0, mode: 'cover', alignX: 0.5, alignY: 0.5,
        offsetXRel: 0, offsetYRel: 0, offsetXPx: 0, offsetYPx: 0,
      };
    } else {
      state.framing = {
        ...f,
        target: { x0: 0.10, y0: 0.00, x1: 0.90, y1: 1.00 },
        zoom: 1.0, mode: 'contain', alignX: 0.5, alignY: 1.0,
        offsetXRel: 0, offsetYRel: 0, offsetXPx: 0, offsetYPx: 0,
      };
    }
    fit();
  };

  api.setZoom = (z) => { state.framing.zoom = +z; fit(); };

  api.setOffsets = (rx = 0, ry = 0, px = 0, py = 0) => {
    state.framing.offsetXRel = +rx;
    state.framing.offsetYRel = +ry;
    state.framing.offsetXPx = px | 0;
    state.framing.offsetYPx = py | 0;
    fit();
  };

  api.setTarget = (x0, y0, x1, y1) => {
    state.framing.target = { x0: +x0, y0: +y0, x1: +x1, y1: +y1 };
    fit();
  };

  api.setAlign = (ax, ay) => {
    state.framing.alignX = +ax;
    state.framing.alignY = +ay;
    fit();
  };

  api.setMode = (m) => { state.framing.mode = (m === 'contain') ? 'contain' : 'cover'; fit(); };

  // Compat extra que usas desde Flutter:
  api.setScale = (s) => { try { engine.model?.scale.set(+s); fit(); } catch {} };
  api.setPosition = (x, y) => { try { engine.model?.position.set(+x, +y); } catch {} };
  api.setAnchor = (ax, ay) => { try { engine.model?.anchor.set(+ax, +ay); fit(); } catch {} };

  // Limpieza opcional
  engine.onDispose?.(() => {
    try { window.removeEventListener('resize', fit); } catch {}
  });
}
