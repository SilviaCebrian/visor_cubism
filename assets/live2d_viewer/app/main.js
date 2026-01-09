// app/main.js
import { Engine } from './engine.js';
import { installFraming } from './plugins/framing.js';

const stageEl = document.getElementById('stage');
const engine = new Engine(stageEl);
engine.api = engine.api || {};

// Definimos el objeto Assistant que Flutter llamará
window.Assistant = {
    load: async (url) => {
        console.log("Intentando cargar modelo desde:", url);
        await engine.boot(url);
        wirePlugins();

        // Fuerza a Pixi a renderizar un frame inmediatamente
        if (engine.app && engine.app.render) {
            engine.app.render();
        }

        return 'ok';
    },
    setMouseTracking: (enabled) => {
        const msg = `--- [JS Message]: Cambiando tracking a ${enabled} ---`;
        if (window.chrome?.webview) window.chrome.webview.postMessage(msg);

        // Asumiendo que 'engine' es tu instancia de la clase Engine
        if (typeof engine !== 'undefined') {
            engine.setMouseTracking(enabled);
        } else {
            console.error("La variable 'engine' no está definida en main.js");
        }
    },
    setFramingConfig: (cfg) => engine.api.setFramingConfig?.(cfg),
    setExpression: (name) => {
        try {
            if (engine.model) engine.model.expression(name);
        } catch (e) { console.error("Error expresión:", e); }
    },
    playMotion: async (cfg) => {
        if (!engine || !engine.model) return;

        let groupName = cfg.group.replace(/\\/g, '/').trim();
        if (groupName.includes('/')) {
            groupName = groupName.split('/').pop().replace('.motion3.json', '');
        }

        const shouldLoop = cfg.loop === true;
        const priority = 3;

        try {
            const mm = engine.model.internalModel.motionManager;
            const settings = engine.model.internalModel.settings;

            // 1. RESPALDO ÚNICO (Solo la primera vez)
            if (!engine._backupIdles && settings.motions['Idle']) {
                engine._backupIdles = [...settings.motions['Idle']];
            }

            // 2. PARADA TOTAL
            mm.stopAllMotions();

            // 3. CASO ESPECIAL: Si el usuario pide "Idle", restauramos siempre
            if (groupName === 'Idle') {
                window.chrome.webview.postMessage("--- [JS]: Restaurando Idles originales ---");
                settings.motions['Idle'] = [...engine._backupIdles];
                if (mm.motionGroups && mm.motionGroups['Idle']) {
                    mm.motionGroups['Idle'] = [];
                }
                await engine.model.motion('Idle', 0, 1); // Ejecutamos con prioridad baja (1)
                return;
            }

            // 4. LÓGICA DE BUCLE VS ÚNICO
            if (shouldLoop) {
                window.chrome.webview.postMessage(`--- [JS]: Modo Bucle: Inyectando ${groupName} en Idle ---`);

                const sourceMotion = settings.motions[groupName];
                if (sourceMotion) {
                    settings.motions['Idle'] = [...sourceMotion];
                    if (mm.motionGroups && mm.motionGroups['Idle']) {
                        mm.motionGroups['Idle'] = [];
                    }
                    // Lanzamos el "Idle inyectado"
                    await engine.model.motion('Idle', 0, priority);
                }
            } else {
                window.chrome.webview.postMessage(`--- [JS]: Modo Único: Lanzando ${groupName} ---`);

                // Si el Idle está modificado, lo restauramos para que no se quede el bucle de fondo
                if (engine._backupIdles) {
                    settings.motions['Idle'] = [...engine._backupIdles];
                    if (mm.motionGroups && mm.motionGroups['Idle']) {
                        mm.motionGroups['Idle'] = [];
                    }
                }

                // Lanzamos la animación pedida como una acción puntual
                await engine.model.motion(groupName, 0, priority);
            }

            engine.model.update(0);
        } catch (e) {
            window.chrome.webview.postMessage("JS_ERROR: " + e.message);
        }
    },
    // Opcional: Para cambiar expresiones (ojos, boca fija)
    setExpression: (name) => {
        if (engine.model) engine.model.expression(name);
    }
};

function wirePlugins() {
    installMotionHooks(engine);
    installFraming(engine);

    window.cubism = window.cubism || {};
    engine._ensureTicker();

    // Avisamos a Flutter que el motor está listo para recibir el modelo
    if (window.chrome?.webview) window.chrome?.webview.postMessage('ready');
}

// Avisamos que el HTML ha cargado
if (window.chrome?.webview) window.chrome?.webview.postMessage('html-alive');