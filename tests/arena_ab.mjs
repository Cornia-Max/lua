// A/B tool for brain settings, harder than the gauntlet test.
//
//   node tests/arena_ab.mjs mirror '{"juke":true}' '{}' [games] [pingSeconds]
//       The AI against a copy of itself, config A vs config B, 1-on-1, sides
//       swapped every other game. The closest thing here to a skilled player:
//       the opponent combos, dashes, reads dashes, counters and ragdoll-cancels.
//   node tests/arena_ab.mjs gauntlet '{"juke":true}' [normal|hard|brutal] [seeds]
//       The wave gauntlet with one config.
//   node tests/arena_ab.mjs pro '{"juke":true}' [seedsPerKit]
//       1-on-1 against each bot kit on the 'pro' profile (fast reactions, lots of
//       forward dashes), with the AI's HP and M1 speed.
import { readFileSync } from 'node:fs';
import { createRequire } from 'node:module';
const require = createRequire(import.meta.url);
const Arena = require('../arena/core.js');
const { LuaBrainHost, extractBrain } = require('../arena/lua_bridge.js');
const BRAIN = extractBrain(readFileSync(new URL('../UndyingHeroAI.lua', import.meta.url), 'utf8'));
const [mode = 'mirror', ...rest] = process.argv.slice(2);
const STATS = ['slams', 'jukes', 'dashDodges', 'evasive', 'counter', 'jumps'];
const addStats = (agg, s) => { for (const k of STATS) agg[k] = (agg[k] || 0) + (s[k] || 0); };
const run = (sim, limit) => { while (!sim.result && sim.time < limit) { sim.step(); sim.drainEvents(); } };

if (mode === 'mirror') {
  const A = JSON.parse(rest[0] || '{}'), B = JSON.parse(rest[1] || '{}');
  const N = Number(rest[2] || 20), ping = Number(rest[3] || 0.09);
  let a = 0, b = 0, draw = 0, aHp = 0, bHp = 0; const sa = {}, sb = {};
  for (let i = 1; i <= N; i++) {
    const swap = i % 2 === 0, host = new LuaBrainHost(BRAIN);
    const sim = Arena.createMatch({ seed: i * 7919, latency: ping, difficulty: 'hard', mode: 'duel', getupImmunity: 0.5 }, host);
    host.configure(sim.agent.id, swap ? B : A);
    const opp = sim.add('hero', 'player', 0, -14, new Arena.AgentController(host, {}));
    host.configure(opp.id, swap ? A : B);
    run(sim, 180);
    const fa = swap ? opp : sim.agent, fb = swap ? sim.agent : opp;
    if (fb.dead && !fa.dead) a++; else if (fa.dead && !fb.dead) b++; else draw++;
    aHp += Math.max(0, fa.hp); bHp += Math.max(0, fb.hp);
    addStats(sa, host.report(fa.id).stats); addStats(sb, host.report(fb.id).stats);
  }
  console.log(`mirror ${N} games @${Math.round(ping * 1000)} ms: A ${JSON.stringify(A)} won ${a}, B ${JSON.stringify(B)} won ${b}, draws ${draw}`);
  console.log(`  HP left on average: A ${(aHp / N).toFixed(0)}, B ${(bHp / N).toFixed(0)}`);
  console.log('  A', JSON.stringify(sa), '\n  B', JSON.stringify(sb));
} else if (mode === 'gauntlet') {
  const cfg = JSON.parse(rest[0] || '{}'), diff = rest[1] || 'hard', N = Number(rest[2] || 12);
  let wins = 0, taken = 0; const agg = {};
  for (let i = 1; i <= N; i++) {
    const host = new LuaBrainHost(BRAIN);
    const sim = Arena.createMatch({ seed: i * 7919, latency: 0.09, difficulty: diff }, host);
    host.configure(sim.agent.id, cfg);
    run(sim, 900);
    if (sim.result === 'win') wins++;
    taken += sim.metrics.damageTaken; addStats(agg, host.report(sim.agent.id).stats);
  }
  console.log(`${diff} gauntlet ${JSON.stringify(cfg)}: won ${wins}/${N}, damage taken ${(taken / N).toFixed(0)} on average`, JSON.stringify(agg));
} else if (mode === 'pro') {
  const cfg = JSON.parse(rest[0] || '{}'), N = Number(rest[1] || 4);
  const kits = ['bruiser', 'cyborg', 'ninja', 'psychic', 'blade', 'monk', 'champion'];
  let wins = 0, games = 0, taken = 0; const agg = {};
  for (const kit of kits) for (let i = 1; i <= N; i++) {
    const host = new LuaBrainHost(BRAIN);
    const sim = Arena.createMatch({ seed: i * 7919 + kit.length * 31, latency: 0.09, difficulty: 'hard', mode: 'duel', botProfile: 'pro', getupImmunity: 0.5 }, host);
    host.configure(sim.agent.id, cfg);
    const opp = sim.add(kit, 'player', 0, -14, new Arena.BotController());
    opp.kit = Object.assign({}, opp.kit, { dmgMul: 1, m1: Object.assign({}, opp.kit.m1, { windup: 0.12, total: 0.3 }) });
    opp.hp = opp.maxHp = 100;
    run(sim, 150);
    games++; if (sim.result === 'win') wins++;
    taken += sim.metrics.damageTaken; addStats(agg, host.report(sim.agent.id).stats);
  }
  console.log(`pro duels ${JSON.stringify(cfg)}: won ${wins}/${games}, damage taken ${(taken / games).toFixed(0)} on average`, JSON.stringify(agg));
} else {
  console.log('modes: mirror | gauntlet | pro (see the top of this file)');
  process.exit(1);
}
