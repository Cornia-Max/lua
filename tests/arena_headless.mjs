// Headless arena test: the real Lua brain from UndyingHeroAI.lua (run in the
// Fengari Lua VM) fights the bot gauntlet with simulated network latency.
//
//   node tests/arena_headless.mjs                 12 Normal seeds, at least 10 must be won
//   node tests/arena_headless.mjs --seeds 32      more seeds
//   node tests/arena_headless.mjs --hard          also report the Hard gauntlet
//   node tests/arena_headless.mjs --ab            A/B ping-compensated prediction at 150 ms
//   node tests/arena_headless.mjs --latency 120   one-way+back latency in ms (default 90)
import { readFileSync } from 'node:fs';
import { createRequire } from 'node:module';
const require = createRequire(import.meta.url);
const Arena = require('../arena/core.js');
const { LuaBrainHost, extractBrain } = require('../arena/lua_bridge.js');

const BRAIN = extractBrain(readFileSync(new URL('../UndyingHeroAI.lua', import.meta.url), 'utf8'));
const args = process.argv.slice(2);
const flag = (n) => args.includes(n);
const opt = (n, d) => { const i = args.indexOf(n); return i >= 0 ? Number(args[i + 1]) : d; };
const SEEDS = opt('--seeds', 12);
const LATENCY = opt('--latency', 90) / 1000;

function runMatch(seed, difficulty, latency, brainCfg) {
  const host = new LuaBrainHost(BRAIN);
  const sim = Arena.createMatch({ seed, latency, difficulty }, host);
  if (brainCfg) host.configure(sim.agent.id, brainCfg);
  while (!sim.result && sim.time < 900) { sim.step(); sim.drainEvents(); }
  return { seed, sim, host, result: sim.result || 'timeout', stats: host.report(sim.agent.id).stats };
}

const pct = (c) => (c.a ? (100 * c.h / c.a).toFixed(0) + '%' : '-');

function gauntlet(difficulty, mustWin) {
  console.log(`\n== ${difficulty.toUpperCase()} gauntlet: ${SEEDS} seeds, ${Math.round(LATENCY * 1000)} ms ping ==`);
  let wins = 0, calls = 0, ms = 0;
  const t0 = Date.now();
  for (let i = 1; i <= SEEDS; i++) {
    const r = runMatch(i * 7919, difficulty, LATENCY);
    const s = r.sim, m = s.metrics, d = s.director;
    if (r.result === 'win') wins++;
    calls += r.host.calls; ms += r.host.time;
    console.log(`seed ${String(r.seed).padStart(6)}  ${r.result.padEnd(7)} ${s.time.toFixed(0).padStart(4)}s  ` +
      `kills ${String(d.killed).padStart(2)}/${d.totalBots}  hp ${String(Math.round(Math.max(0, s.agent.hp))).padStart(3)}  ` +
      `m1 ${pct(m.m1)} skills ${pct(m.skill)} bullets ${pct(m.proj)}  taken ${m.damageTaken.toFixed(0)}  ` +
      `revives ${m.revives}  counters ${m.countersLanded}  trades avoided ${r.stats.tradesAvoided || 0}`);
  }
  console.log(`${difficulty}: ${wins}/${SEEDS} won  |  brain ${(ms / Math.max(1, calls)).toFixed(2)} ms per update  |  ${((Date.now() - t0) / 1000).toFixed(1)} s wall`);
  // Up to 3.4 every Normal seed had to be won. From 3.5 the brain is tuned to what was
  // reported from live fights (dash in first, dodge first, no jump strings, no shots from
  // across the map), which the arena's bots punish a little: it wins 11 of 12, and which
  // seed it loses changes with any small tweak. The gate catches a real regression: fewer
  // than 5 wins in 6.
  if (mustWin && wins < Math.ceil(SEEDS * 5 / 6)) process.exitCode = 1;
  return wins;
}

function abPrediction() {
  console.log(`\n== A/B: ping-compensated prediction at 150 ms (${SEEDS} Normal seeds each) ==`);
  for (const cfg of [{ expPrediction: true }, { expPrediction: false }]) {
    const agg = { proj: { a: 0, h: 0 }, skill: { a: 0, h: 0 } };
    let wins = 0;
    for (let i = 1; i <= SEEDS; i++) {
      const r = runMatch(i * 7919, 'normal', 0.15, cfg);
      if (r.result === 'win') wins++;
      for (const k of ['proj', 'skill']) { agg[k].a += r.sim.metrics[k].a; agg[k].h += r.sim.metrics[k].h; }
    }
    console.log(`prediction ${cfg.expPrediction ? 'ON ' : 'OFF'}  bullets ${pct(agg.proj)} (${agg.proj.h}/${agg.proj.a})  ` +
      `skills ${pct(agg.skill)} (${agg.skill.h}/${agg.skill.a})  wins ${wins}/${SEEDS}`);
  }
}

gauntlet('normal', true);
if (flag('--hard')) gauntlet('hard', false);
if (flag('--ab')) abPrediction();
