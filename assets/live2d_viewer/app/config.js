// config.js (JS puro)
// export const smileCfg = {
//   durationMs: 1200,
//   easeK: 0.18,
//   eyeCloseTarget: 0.0,
//   eyeEaseK: 0.25,
//   eyeEaseKFast: 0.5,
//   mouthForm: 0.8,
//   mouthSmile: 1.0,
//   mouthOpenY: 0.2,
//   browLiftY: 0.3,
//   eyeTailMs: 330, 
//   // tiempos de control visual
//   holdTailMs: 120,        // cola de congelado de ojos tras soltar la sonrisa
//   blinkRearmDelayMs: 240, // rearmar blink después de la cola
// };

export const eyeKeeperCfg = {
  enabled: true,
  minOpenLook: 0.05,
  minOpenSuppressed: 0.0,
};

// export const neutralIdleCfg = {
//   enabled: true,
//   strength: 0.08,
//   target: {
//     // ids que uses en tu idle neutral…
//   },
//   // recuerda incluir estos ids si usas el “skip”
//   skipWhenLook: new Set([
//     'ParamEyeLOpen', 'ParamEyeROpen',
//     'ParamEyeBallX', 'ParamEyeBallY',
//     'ParamAngleX', 'ParamAngleY',
//   ]),
// };

export const lookCfg = {
  holdMs: 900,
  smooth: 0.18,
  angleX: 30,
  angleY: 15,
  eyeX: 1.0,
  eyeY: 1.0,
  // opcional para rigs invertidos
  flipX: false,
  flipY: false,
};
