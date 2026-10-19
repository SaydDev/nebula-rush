/**
 * Sintetizador dos efeitos sonoros do Nebula Rush. Gera WAVs 16-bit mono em assets/sfx/.
 * Todos os sons são originais (síntese pura), então não há licença de terceiros.
 *
 *   npm run sfx
 */
import { mkdirSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const RATE = 22050;
const OUT = join(dirname(fileURLToPath(import.meta.url)), '..', '..', 'assets', 'sfx');

type Wave = 'sine' | 'square' | 'saw' | 'triangle';

/** Gerador de ruído determinístico (o mesmo som a cada execução). */
function makeNoise(seed: number): () => number {
  let s = seed >>> 0;
  return () => {
    s = (s * 1664525 + 1013904223) >>> 0;
    return (s / 4294967296) * 2 - 1;
  };
}

function osc(wave: Wave, phase: number): number {
  const p = phase - Math.floor(phase);
  switch (wave) {
    case 'sine':
      return Math.sin(p * Math.PI * 2);
    case 'square':
      return p < 0.5 ? 1 : -1;
    case 'saw':
      return p * 2 - 1;
    case 'triangle':
      return 1 - 4 * Math.abs(p - 0.5);
  }
}

class Buffer2 {
  readonly data: Float32Array;
  constructor(seconds: number) {
    this.data = new Float32Array(Math.ceil(seconds * RATE));
  }

  private add(index: number, value: number): void {
    this.data[index] = (this.data[index] ?? 0) + value;
  }

  /** Tom com frequência variando de f0 a f1 (exponencial) e envelope ataque/queda. */
  tone(opts: {
    start?: number;
    duration: number;
    f0: number;
    f1?: number;
    wave?: Wave;
    volume?: number;
    attack?: number;
    vibrato?: number;
  }): this {
    const { start = 0, duration, f0, f1 = f0, wave = 'sine', volume = 0.5, attack = 0.005, vibrato = 0 } = opts;
    const n = Math.floor(duration * RATE);
    const offset = Math.floor(start * RATE);
    let phase = 0;
    for (let i = 0; i < n && offset + i < this.data.length; i++) {
      const t = i / n;
      const f = f0 * Math.pow(f1 / f0, t) * (1 + vibrato * Math.sin(i / RATE * 2 * Math.PI * 7));
      phase += f / RATE;
      const env = Math.min(1, i / RATE / attack) * Math.pow(1 - t, 1.6);
      this.add(offset + i, osc(wave, phase) * env * volume);
    }
    return this;
  }

  /** Ruído filtrado (passa-baixa de 1 polo com corte variando de c0 a c1, em Hz). */
  noise(opts: { start?: number; duration: number; c0: number; c1?: number; volume?: number; seed?: number; curve?: number }): this {
    const { start = 0, duration, c0, c1 = c0, volume = 0.5, seed = 7, curve = 1.4 } = opts;
    const rnd = makeNoise(seed);
    const n = Math.floor(duration * RATE);
    const offset = Math.floor(start * RATE);
    let y = 0;
    for (let i = 0; i < n && offset + i < this.data.length; i++) {
      const t = i / n;
      const cutoff = c0 * Math.pow(c1 / c0, t);
      const a = 1 - Math.exp((-2 * Math.PI * cutoff) / RATE);
      y += a * (rnd() - y);
      const env = Math.min(1, i / (RATE * 0.003)) * Math.pow(1 - t, curve);
      this.add(offset + i, y * env * volume * 2.2);
    }
    return this;
  }

  /** Normaliza para o pico pedido e grava o WAV. */
  save(name: string, peak = 0.9): void {
    let max = 0;
    for (const v of this.data) max = Math.max(max, Math.abs(v));
    const gain = max > 0 ? peak / max : 1;
    const bytes = new DataView(new ArrayBuffer(44 + this.data.length * 2));
    const ascii = (offset: number, text: string) => {
      for (let i = 0; i < text.length; i++) bytes.setUint8(offset + i, text.charCodeAt(i));
    };
    ascii(0, 'RIFF');
    bytes.setUint32(4, 36 + this.data.length * 2, true);
    ascii(8, 'WAVE');
    ascii(12, 'fmt ');
    bytes.setUint32(16, 16, true);
    bytes.setUint16(20, 1, true);
    bytes.setUint16(22, 1, true);
    bytes.setUint32(24, RATE, true);
    bytes.setUint32(28, RATE * 2, true);
    bytes.setUint16(32, 2, true);
    bytes.setUint16(34, 16, true);
    ascii(36, 'data');
    bytes.setUint32(40, this.data.length * 2, true);
    this.data.forEach((v, i) => {
      const s = Math.max(-1, Math.min(1, v * gain));
      bytes.setInt16(44 + i * 2, Math.round(s * 32767), true);
    });
    writeFileSync(join(OUT, `${name}.wav`), new Uint8Array(bytes.buffer));
    console.log(`  ${name}.wav  ${(this.data.length / RATE).toFixed(2)} s`);
  }
}

const note = (semitonesFromA4: number) => 440 * Math.pow(2, semitonesFromA4 / 12);

mkdirSync(OUT, { recursive: true });
console.log(`Gerando efeitos em ${OUT}`);

// Tiro: blip curto e suave (toca muitas vezes, então é discreto).
new Buffer2(0.07).tone({ duration: 0.07, f0: 1500, f1: 520, wave: 'square', volume: 0.25 }).tone({
  duration: 0.05,
  f0: 3000,
  f1: 1200,
  wave: 'sine',
  volume: 0.15,
}).save('shot', 0.55);

// Acerto: estalo metálico.
new Buffer2(0.05).noise({ duration: 0.05, c0: 6000, c1: 1500, volume: 0.6, seed: 3 }).tone({
  duration: 0.04,
  f0: 900,
  f1: 400,
  wave: 'triangle',
  volume: 0.3,
}).save('hit', 0.6);

// Explosão de inimigo.
new Buffer2(0.45)
  .noise({ duration: 0.45, c0: 3500, c1: 180, volume: 0.8, seed: 11 })
  .tone({ duration: 0.3, f0: 180, f1: 45, wave: 'sine', volume: 0.6 })
  .save('explode');

// Explosão grande (elites, chefes).
new Buffer2(1.1)
  .noise({ duration: 1.1, c0: 2600, c1: 90, volume: 0.9, seed: 21, curve: 1.1 })
  .noise({ start: 0.08, duration: 0.7, c0: 5000, c1: 300, volume: 0.35, seed: 5 })
  .tone({ duration: 0.8, f0: 120, f1: 32, wave: 'sine', volume: 0.8 })
  .save('big_explode', 0.95);

// Potência: arpejo ascendente brilhante.
{
  const b = new Buffer2(0.42);
  [3, 7, 10, 15].forEach((n, i) =>
    b.tone({ start: i * 0.07, duration: 0.16, f0: note(n), wave: 'square', volume: 0.25 }).tone({
      start: i * 0.07,
      duration: 0.16,
      f0: note(n + 12),
      wave: 'sine',
      volume: 0.2,
    }),
  );
  b.save('power', 0.8);
}

// Moeda: "plim" de duas notas.
new Buffer2(0.18)
  .tone({ duration: 0.06, f0: note(14), wave: 'square', volume: 0.3 })
  .tone({ start: 0.05, duration: 0.13, f0: note(19), wave: 'square', volume: 0.3 })
  .save('coin', 0.6);

// Escudo: varredura ascendente com vibrato.
new Buffer2(0.5)
  .tone({ duration: 0.5, f0: 300, f1: 1400, wave: 'triangle', volume: 0.5, attack: 0.03, vibrato: 0.03 })
  .tone({ duration: 0.5, f0: 450, f1: 2100, wave: 'sine', volume: 0.3, attack: 0.03 })
  .save('shield', 0.75);

// Nave atingida: ruído áspero + baque grave.
new Buffer2(0.8)
  .noise({ duration: 0.8, c0: 4000, c1: 120, volume: 0.9, seed: 33, curve: 1.2 })
  .tone({ duration: 0.6, f0: 220, f1: 40, wave: 'saw', volume: 0.45 })
  .save('player_hit', 0.95);

// Alerta de chefe: sirene de dois tons, três vezes.
{
  const b = new Buffer2(1.35);
  for (let i = 0; i < 3; i++) {
    b.tone({ start: i * 0.44, duration: 0.2, f0: 880, wave: 'square', volume: 0.3, attack: 0.01 });
    b.tone({ start: i * 0.44 + 0.2, duration: 0.22, f0: 660, wave: 'square', volume: 0.3, attack: 0.01 });
  }
  b.save('warning', 0.7);
}

// Nova: onda de energia subindo + estrondo.
new Buffer2(1.0)
  .noise({ duration: 1.0, c0: 300, c1: 7000, volume: 0.5, seed: 44, curve: 1.8 })
  .tone({ duration: 0.9, f0: 120, f1: 1800, wave: 'saw', volume: 0.3, attack: 0.02 })
  .tone({ start: 0.15, duration: 0.8, f0: 90, f1: 30, wave: 'sine', volume: 0.7 })
  .save('nova', 0.95);

// Vitória: fanfarra curta.
{
  const b = new Buffer2(1.1);
  ([
    [0, 3],
    [0.12, 7],
    [0.24, 10],
    [0.4, 15],
  ] as [number, number][]).forEach(([t, n]) => {
    b.tone({ start: t, duration: t === 0.4 ? 0.7 : 0.18, f0: note(n), wave: 'square', volume: 0.25 });
    b.tone({ start: t, duration: t === 0.4 ? 0.7 : 0.18, f0: note(n - 12), wave: 'triangle', volume: 0.3 });
  });
  b.save('victory', 0.8);
}

// Derrota: notas descendo.
{
  const b = new Buffer2(1.0);
  [7, 3, 0, -5].forEach((n, i) =>
    b.tone({ start: i * 0.2, duration: i === 3 ? 0.6 : 0.22, f0: note(n), f1: note(n - (i === 3 ? 2 : 0)), wave: 'triangle', volume: 0.4 }),
  );
  b.save('defeat', 0.75);
}

// Clique de interface.
new Buffer2(0.035).tone({ duration: 0.035, f0: 1800, f1: 1100, wave: 'sine', volume: 0.5 }).save('click', 0.45);

console.log('Pronto.');
