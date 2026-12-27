// Baku recipe: assets/showcase/cyberpunk/cyber_bollard.glb
// Street bollard: bolted octagonal foot, fluted dark shaft and a caged cyan/magenta light collar.
// 0.24 m across, 0.95 m tall, base at z = 0.

import { Atlas, Kit, NEON, exportAsset, metal, mix3, resetEmptyScene, rot, scale3 } from './cyberpunk_kit.js';

await resetEmptyScene();
const { cyan, magenta } = NEON;
const atlas = new Atlas(64);
atlas.swatch('cyan', cyan);
atlas.swatch('magenta', magenta);
// Collar wrap: cyan rising into magenta with bright scan rings.
atlas.cell('collar', 0, 16, 32, 48, 1, 1).fill((x, y) => {
  const ring = Math.exp(-(((y * 5) % 1 - 0.5) ** 2) * 30);
  return mix3(scale3(mix3(cyan, magenta, y), 0.62), mix3(mix3(cyan, magenta, y), [1, 1, 1], 0.6), ring);
});
const shell = metal('bollard_steel', { base: [0.34, 0.36, 0.42], metallic: 0.7, rough: 0.32, rust: 0.15, seed: 801, coat: 0.3 });
const trim = metal('bollard_trim', { base: [0.17, 0.18, 0.22], metallic: 0.6, rough: 0.42, rust: 0.2, seed: 809 });
const glow = atlas.material('bollard_glow', 6.5, { roughness: 0.2 });
const [SHELL, TRIM, GLOW] = [0, 1, 2];
const R = (n) => atlas.rect(n);

const k = new Kit();
const oct = 0.5;
k.turn([[0.128, 0], [0.128, 0.022], [0.112, 0.036], [0.095, 0.036]], 8, TRIM, { facet: true, phase: oct, crease: 10 });
for (let i = 0; i < 4; i++) k.at([0, 0, 0], rot('z', i * 90 + 45), () => k.at([0.103, 0, 0.030], null, () => k.turn([[0.012, 0], [0.010, 0.012], [0, 0.013]], 6, SHELL, { crease: 95 })));
k.turn([[0.096, 0.034], [0.082, 0.075], [0.082, 0.60], [0.092, 0.625], [0.092, 0.655], [0.074, 0.660]], 16, SHELL, { uv: 1 });
// Flutes with an accent light let into the front pair.
for (let i = 0; i < 8; i++) {
  k.at([0, 0, 0], rot('z', i * 45), () => k.box(-0.012, 0.012, -0.093, -0.078, 0.10, 0.58, 0.004, TRIM, { skip: 'Y' }));
}
for (const a of [0, 180]) k.at([0, 0, 0], rot('z', a), () => k.box(-0.005, 0.005, -0.096, -0.092, 0.16, 0.52, 0, GLOW, { rect: R('cyan'), skip: 'Y' }));
// Light collar with ring guards.
k.turn([[0.076, 0.655], [0.076, 0.845]], 16, GLOW, { rect: R('collar') });
for (const z of [0.700, 0.752, 0.804]) k.turn([[0.074, z - 0.006], [0.092, z - 0.004], [0.092, z + 0.004], [0.074, z + 0.006]], 16, TRIM, { crease: 50 });
for (let i = 0; i < 6; i++) k.at([0, 0, 0], rot('z', i * 60 + 30), () => k.box(-0.006, 0.006, -0.094, -0.075, 0.655, 0.846, 0.002, TRIM, { skip: 'Y' }));
// Domed cap.
k.turn([[0.074, 0.842], [0.094, 0.848], [0.098, 0.862], [0.098, 0.895], [0.084, 0.920], [0.050, 0.938], [0, 0.945]], 16, SHELL, { uv: 1, crease: 40 });
k.turn([[0.056, 0.932], [0.052, 0.944], [0.044, 0.950], [0.034, 0.936]], 16, GLOW, { rect: R('magenta'), crease: 95 });

return exportAsset(k, 'CyberBollard', 'cyber_bollard', [shell, trim, glow], typeof params === 'undefined' ? null : params);
