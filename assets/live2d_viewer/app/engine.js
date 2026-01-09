// app/engine.js
export class Engine {
    constructor(stageEl) {
        this.stageEl = stageEl;
        this.PIXI = window.PIXI;
        this.Live2DModel = this.PIXI?.live2d?.Live2DModel;
        this.app = null;
        this.model = null;
        this.baseUrl = "";

        this.state = {
            oneShotActive: false,
            idle: true,
            idleMode: 'static',
            idleSuppressed: false,
            idleResumeAt: 0,
            activeGroup: 'Idle',
            trackingEnabled: true,
            look: { tx: 0, ty: 0, cx: 0, cy: 0, holdMs: 300, holdTimer: 0, smooth: 0.18 }// ¿se usa?
        };

        this.postUpdate = []; // [{prio, fn}]
        this._tickerAttached = false;
        this.state.eyeOverride = false;   // cuando true, ninguna capa debe tocar los ojos
        this.state.releaseAt = 0;       // timestamp ms de cooldown tras liberar control
        this.state.eyeFreezeUntil = 0;    // hasta cuándo congelar apertura de ojos
        this.state.eyeFreezeL = null;     // valor L a mantener
        this.state.eyeFreezeR = null;     // valor R a mantener
    }

    addPostUpdate(fn, prio = 0) { this.postUpdate.push({ prio, fn }); this.postUpdate.sort((a, b) => a.prio - b.prio); }
    _runPostUpdate() { for (const { fn } of this.postUpdate) fn?.(this); }
    now() { return Date.now(); }
    inCooldown() { return this.now() < (this.state.releaseAt || 0); }

    setMouseTracking(enabled) {
        this.state.trackingEnabled = enabled;

        if (!this.model) return;

        const fc = this.model.internalModel?.focusController;
        if (!fc) return;

        if (!enabled) {
            // Forzamos mirada al frente
            this.lookAt(0, 0, true);

            // Bloqueamos el update
            this.__oldUpdate = fc.update;
            fc.update = () => {
                fc.focusX = 0;
                fc.focusY = 0;
            };

            // IMPORTANTE: También desactivamos la interactividad del modelo
            this.model.interactive = false;
        } else {
            // Restauramos
            if (this.__oldUpdate) {
                fc.update = this.__oldUpdate;
            }
            this.model.interactive = true;
        }
    }
    async boot(modelUrl) {
        this.baseUrl = modelUrl.substring(0, modelUrl.lastIndexOf('/') + 1);
        if (this.app) {
            this.app.destroy(true);
        }

        // 1. Configuramos la App ligada al elemento stage (el DIV)
        this.app = new PIXI.Application({
            width: this.stageEl.clientWidth || 800,
            height: this.stageEl.clientHeight || 600,
            backgroundAlpha: 0,
            antialias: true,
            resolution: window.devicePixelRatio || 1,
            autoDensity: true,
            resizeTo: this.stageEl // Se ajusta al DIV, no a toda la ventana
        });

        this.stageEl.innerHTML = '';
        this.stageEl.appendChild(this.app.view);

        try {
            this.model = await PIXI.live2d.Live2DModel.from(modelUrl);
            this.app.stage.addChild(this.model);
            this.model.anchor.set(0.5, 0.5);
            this.setMouseTracking(false);

            const resizeModel = () => {
                // Obtenemos el tamaño real del contenedor blanco
                const w = this.app.screen.width;
                const h = this.app.screen.height;

                if (w === 0 || h === 0) return;

                // Calculamos cuánto mide el modelo originalmente
                const modelW = this.model.width / this.model.scale.x;
                const modelH = this.model.height / this.model.scale.y;

                // Ajustamos para que ocupe el 90% del lado más pequeño del contenedor
                const scaleX = (w / modelW) * 0.9;
                const scaleY = (h / modelH) * 0.9;
                const finalScale = Math.min(scaleX, scaleY);

                this.model.scale.set(finalScale, finalScale);

                // Centramos exactamente en el medio del contenedor
                this.model.x = w / 2;
                this.model.y = h / 2;
            };

            // Ejecutar ajuste inicial y suscribirse a cambios
            resizeModel();
            this.app.renderer.on('resize', resizeModel);

            this.app.ticker.start();
            console.log("Agaporni ajustado al contenedor");

        } catch (e) {
            console.error("Error en boot:", e);
        }
    }

    // ---- Parámetros Cubism helpers ----
    setParam(id, v) {
        try {
            const core = this.model.internalModel?.coreModel;
            (core?.setParameterValueById?.bind(core) ?? this.model.setParameterValueById?.bind(this.model))?.(id, v);
        } catch { }
    }
    getParam(id) {
        try {
            const core = this.model?.internalModel?.coreModel;
            return core?.getParameterValueById?.bind(core)?.(id);
        } catch { return undefined; }
    }

    // ---- Mirada ----
    lookAt(x, y, instant = false) {
        try {
            // 🔒 si hay una animación que quiere controlar los ojos, ignoramos
            if (this.state.eyeOverride && !instant) {
                // console.log('[Engine.lookAt] bloqueado por eyeOverride');
                return;
            }

            const im = this.model?.internalModel;
            const fc = im?.focusController;
            if (!fc) return;

            const nx = Math.max(-1, Math.min(1, +x));
            const ny = Math.max(-1, Math.min(1, +y));

            fc.focus(nx, ny, instant);
        } catch (err) {
            console.warn('[Engine.lookAt error]', err);
        }
    }

    isLookActive() { const s = this.state.look; return s.holdTimer > 0 || Math.abs(s.tx) > 0.01 || Math.abs(s.ty) > 0.01; }

    // ---- Idle / blink ----
    suppressIdleFor(ms) {
        this.state.idleSuppressed = true;
        this.state.idleResumeAt = Date.now() + ms + 150;
        try { this.model?.internalModel?.motionManager?.stopAllMotions(); } catch { }
    }

    startIdle() {
        // Esperar si seguimos en cooldown (evita flicker)
        if (this.inCooldown()) {
            const wait = Math.max((this.state.releaseAt - this.now()) + 10, 0);
            setTimeout(() => this.startIdle(), wait);
            return;
        }

        try { this.model.internalModel?.motionManager?.stopAllMotions(); } catch { }
        if (this.state.idleMode === 'motion') {
            this.model.motion('Idle')?.play({ loop: true, priority: 1 });
        }
    }
    isAnyMotionPlaying() {
        try {
            const mm = this.model?.internalModel?.motionManager;
            if (!mm) return false;

            // Si la prioridad es 3, asumimos que el usuario tiene el control absoluto
            if (mm._currentPriority >= 3) return true;

            const queue = mm._motionQueueManager || mm.motionQueueManager;
            return queue ? queue._entries.some(e => e && !e._finished) : false;
        } catch { return false; }
    }

    maybeResumeIdle() {
        const mm = this.model?.internalModel?.motionManager;
        if (!mm) return;

        // Si lanzamos algo con prioridad 3 (nuestro inicio de animación), 
        // esperamos a que baje para dejar al sistema Idle nativo actuar
        if (mm.state && mm.state.currentPriority >= 3) return;

        if (!this.isAnyMotionPlaying()) {
            // startIdle simplemente deja que el motor haga su trabajo
            this.startIdle();
        }
    }
    
    // ---- Blink runtime toggle (version-agnostic) ----
    _savedEyeBlink = null;
    toggleEyeBlink(disable) {
        const im = this.model?.internalModel; if (!im) return;
        if (this._savedEyeBlink === null && (im.eyeBlink ?? im._eyeBlink)) this._savedEyeBlink = im.eyeBlink ?? im._eyeBlink;
        if (disable) {
            if ('eyeBlink' in im) im.eyeBlink = null;
            if ('_eyeBlink' in im) im._eyeBlink = null;
        } else {
            if ('eyeBlink' in im) im.eyeBlink = this._savedEyeBlink;
            if ('_eyeBlink' in im) im._eyeBlink = this._savedEyeBlink;
        }
    }

    // ---- Ticker util ----
    _ensureTicker() {
        if (this._tickerAttached || !this.app) return;
        const last = (this.PIXI?.UPDATE_PRIORITY?.UTILITY ?? -50) - 1;
        // puedes enganchar watchers ligeros aquí si quieres
        this.app.ticker.add(() => this.maybeResumeIdle(), undefined, last + 99);
        this._tickerAttached = true;
    }

    // ⬇️ NUEVO: corta/evapora la motion activa (incluida la que deja la "gota")
    cancelActive(fadeOutMs = 120) {
        try {
            const im = this.model?.internalModel;
            const mm = im?.motionManager;
            if (!mm) return;

            // 1️⃣ Forzar fin inmediato de cualquier cola
            if (mm._motionQueueManager && typeof mm._motionQueueManager._entries === 'object') {
                for (const e of mm._motionQueueManager._entries) {
                    if (e?.motion) {
                        // corta su fade
                        e.motion.setFadeOutTime?.(fadeOutMs / 1000);
                        // márcala como terminada
                        e._state = 3; // CubismMotionQueueEntryState.Finished
                    }
                }
                mm._motionQueueManager._entries.length = 0;
            }

            // 2️⃣ Limpieza de reservas internas
            if (Array.isArray(mm._motions)) mm._motions.length = 0;
            if (Array.isArray(mm._reserveMotions)) mm._reserveMotions.length = 0;

            // 3️⃣ Notifica al modelo para refrescar
            mm._currentPriority = 0;
            mm._reservePriority = 0;
            mm._currentMotion = null;

            // Evita que Idle reaparezca en el mismo frame
            this.state.releaseAt = this.now() + fadeOutMs + 100;
            this._ensureTicker();
        } catch (err) {
            console.warn('[cancelActive error]', err);
        }
    }
}
