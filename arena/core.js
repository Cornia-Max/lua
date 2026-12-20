/*
  Undying Hero AI :: test arena simulation core
  ---------------------------------------------------------------------------
  Deterministic battlegrounds-style simulation used to test the Lua brain.
  Runs in the browser (window.Arena) and headless in Node (module.exports).

  Units are Roblox-like: studs, seconds, 100 HP characters. The AI fighter's
  kit models the researched Undying Hero moves; the bots are original
  archetypes with genre powers (projectiles, beams, counters, grabs, rushes).
*/
(function (root, factory) {
  if (typeof module === 'object' && module.exports) module.exports = factory();
  else root.Arena = factory();
})(typeof self !== 'undefined' ? self : this, function () {
  'use strict';

  const DT = 1 / 60;
  const GRAVITY = 120;
  const hyp = (x, z) => Math.sqrt(x * x + z * z);
  const clamp = (v, a, b) => (v < a ? a : v > b ? b : v);

  function makeRng(seed) {
    let s = (Math.floor(Math.abs(seed)) % 2147483646) + 1;
    return () => (s = (s * 16807) % 2147483647) / 2147483647;
  }

  /* ------------------------------------------------------------------ MAP */
  const MAP = (() => {
    const boxes = [];
    const B = (x, z, w, d, h, style) => boxes.push({ x, z, hw: w / 2, hd: d / 2, h, style });
    // perimeter
    B(0, -218, 440, 4, 16, 'perimeter'); B(0, 218, 440, 4, 16, 'perimeter');
    B(-218, 0, 4, 440, 16, 'perimeter'); B(218, 0, 4, 440, 16, 'perimeter');
    // city
    B(-125, -125, 70, 60, 70, 'tower'); B(125, -125, 60, 70, 92, 'tower');
    B(-125, 125, 60, 60, 55, 'office'); B(125, 125, 70, 60, 66, 'office');
    B(0, -168, 90, 30, 40, 'mall'); B(0, 168, 90, 30, 34, 'mall');
    B(-170, 0, 30, 80, 46, 'block'); B(170, 0, 30, 80, 52, 'block');
    B(-62, -80, 22, 18, 18, 'shop'); B(62, 80, 22, 18, 18, 'shop');
    B(72, -70, 18, 22, 22, 'shop'); B(-72, 70, 18, 22, 22, 'shop');
    // low plaza walls (wall-combo material)
    B(-48, 0, 3, 26, 7, 'wall'); B(48, 0, 3, 26, 7, 'wall');
    B(0, -50, 26, 3, 7, 'wall'); B(0, 50, 26, 3, 7, 'wall');
    const circles = [{ x: 0, z: 0, r: 7, h: 3, style: 'fountain' }];
    const rocks = [[30, -28, 2.5], [-34, 26, 3], [25, 35, 2], [-28, -36, 2.4], [86, 44, 3.2], [-90, -48, 2.8]];
    for (const [x, z, r] of rocks) circles.push({ x, z, r, h: r * 1.2, style: 'rock' });
    for (let i = 0; i < 12; i++) {
      const a = (i / 12) * Math.PI * 2 + 0.26;
      const x = Math.cos(a) * 96, z = Math.sin(a) * 96;
      if (!boxes.some(b => Math.abs(x - b.x) < b.hw + 4 && Math.abs(z - b.z) < b.hd + 4)) circles.push({ x, z, r: 1.4, h: 14, style: 'tree' });
    }
    for (let i = 0; i < 8; i++) {
      const a = (i / 8) * Math.PI * 2 + Math.PI / 8;
      circles.push({ x: Math.cos(a) * 36, z: Math.sin(a) * 36, r: 0.5, h: 11, style: 'lamp' });
    }
    const spawns = [[90, 10], [-90, -10], [10, -95], [-10, 95], [78, 40], [-78, -40], [40, -84], [-40, 84]];
    return { size: 220, boxes, circles, spawns, start: [0, 22] };
  })();

  /* ---------------------------------------------------------------- KITS */
  // Hit option fields: dmg stun ragdoll kb up blockable hitsRagdoll kind guard
  // blockedDmg ragdollBlocker counterable fx
  const S = o => Object.assign({ windup: 0.3, dur: 0.8, cd: 8, range: 6, attackKind: 'melee', token: 'skill' }, o);

  const HERO_SKILLS = [
    S({ id: 'grave_maker', name: 'Grave Maker', key: 'b1', windup: 0.38, dur: 1.3, cd: 16, range: 7.5, anim: 'slam', threat: 0.5,
      fire(sim, f, a) {
        const cx = f.x + f.fx * 3, cz = f.z + f.fz * 3;
        const hits = sim.aoe(f, cx, cz, 5.2, { dmg: 6, ragdoll: 1.3, kb: 6, up: 22, blockable: false, hitsRagdoll: true, kind: 'melee', fx: 'crater', name: 'Grave Maker' }, 'skill');
        sim.fx('crater', cx, 0, cz, { r: 5.5 });
        a.data.primary = hits[0] || null;
      },
      tick(sim, f, a) {
        if (!a.data.slammed && a.t >= 0.88) {
          a.data.slammed = true;
          const p = a.data.primary;
          if (p && !p.dead && hyp(p.x - f.x, p.z - f.z) < 14) {
            p.x = f.x + f.fx * 2.6; p.z = f.z + f.fz * 2.6; p.y = 0; p.vx = p.vz = p.vy = 0;
            sim.aoe(f, p.x, p.z, 4.5, { dmg: 8.5, ragdoll: 1.1, kb: 16, up: 6, blockable: false, hitsRagdoll: true, kind: 'melee', fx: 'crater', name: 'Grave Maker' }, null);
            sim.fx('crater', p.x, 0, p.z, { r: 4.5 });
          }
        }
      } }),
    S({ id: 'blast_breaker', name: 'Blast Breaker', key: 'b2', windup: 0.2, dur: 1.3, cd: 22, range: 26, anim: 'pistols', attackKind: 'ranged', token: 'ranged', threat: 0.95, aim: true,
      fire(sim, f, a) { a.data.shots = 0; },
      tick(sim, f, a) {
        while (a.data.shots < 10 && a.t >= 0.2 + a.data.shots * 0.07) {
          const side = a.data.shots % 2 ? 0.6 : -0.6;
          const spread = (sim.rng() - 0.5) * 0.05;
          const dx = f.fx * Math.cos(spread) - f.fz * Math.sin(spread);
          const dz = f.fz * Math.cos(spread) + f.fx * Math.sin(spread);
          sim.projectile(f, { x: f.x - f.fz * side + f.fx, z: f.z + f.fx * side + f.fz, y: 3.3, vx: dx * 110, vz: dz * 110, r: 0.6, life: 26 / 110, kind: 'bullet',
            hit: { dmg: 1.21, stun: 0.3, kb: 6, blockable: true, blockedDmg: 0.2, guard: 4, hitsRagdoll: true, kind: 'ranged', counterable: false, name: 'Blast Breaker' } });
          a.data.shots++;
        }
      } }),
    S({ id: 'point_blank', name: 'Point Blank', key: 'b3', windup: 0.05, dur: 1.0, cd: 18.5, range: 18, anim: 'charge', threat: 0.45,
      fire(sim, f, a) { a.data.charging = true; },
      tick(sim, f, a) {
        if (!a.data.charging) return;
        if (a.t <= 0.45) {
          f.vx = f.fx * 55; f.vz = f.fz * 55;
          const e = sim.firstInFront(f, 3.4, 0.6);
          if (e) {
            a.data.charging = false; f.vx = f.vz = 0;
            sim.attempt(f, 'skill');
            const r = sim.applyHit(f, e, { dmg: 21, ragdoll: 1.6, kb: 58, up: 16, kind: 'charge', blockable: true, blockedDmg: 5, guard: 0, ragdollBlocker: true, hitsRagdoll: true, fx: 'shotgun', name: 'Point Blank' });
            if (r === 'hit' || r === 'blocked') sim.landed(f, 'skill');
            sim.fx('shotgun', f.x + f.fx * 2, 3, f.z + f.fz * 2, { dx: f.fx, dz: f.fz });
          }
        } else {
          a.data.charging = false; f.vx = f.vz = 0;
          sim.fx('shotgun', f.x + f.fx * 2, 3, f.z + f.fz * 2, { dx: f.fx, dz: f.fz });
          sim.arc(f, 8, 0.55, { dmg: 10, stun: 1.0, kb: 8, kind: 'ranged', counterable: false, hitsRagdoll: true, name: 'Point Blank' }, 'skill', 2);
        }
      } }),
    S({ id: 'crossfire', name: 'Crossfire', key: 'b4', windup: 0, dur: 1.0, cd: 22, range: 8, anim: 'counter', attackKind: null, token: 'counter',
      start(sim, f) { f.counterStance = 0.95; f.counterKind = 'crossfire'; } }),
  ];

  const HERO_AWAKENED = [
    S({ id: 'sky_high', name: 'Sky High', key: 'a1', windup: 0.3, dur: 1.2, cd: 16, range: 7, anim: 'uppercut', threat: 0.45,
      fire(sim, f) { sim.arc(f, 7, 0.3, { dmg: 33, ragdoll: 1.8, kb: 10, up: 42, guard: 70, kind: 'melee', fx: 'launch', name: 'Sky High' }, 'skill', 3); } }),
    S({ id: 'stay_put', name: 'Stay Put', key: 'a2', windup: 0.35, dur: 1.2, cd: 18, range: 10, anim: 'slam', threat: 0.5,
      fire(sim, f) {
        sim.aoe(f, f.x, f.z, 10, { dmg: 25, stun: 2.6, blockable: false, kind: 'melee', fx: 'walls', name: 'Stay Put' }, 'skill');
        sim.fx('walls', f.x, 0, f.z, { r: 10 });
      } }),
    S({ id: 'devastation', name: 'Devastation', key: 'a3', windup: 0.45, dur: 1.8, cd: 27, range: 40, anim: 'devastation', attackKind: 'ranged', threat: 0.6,
      fire(sim, f) {
        const e = sim.firstInFront(f, 8, 0.5);
        sim.attempt(f, 'skill');
        if (e) {
          const r = sim.applyHit(f, e, { dmg: 999, ragdoll: 2.5, kb: 30, up: 30, blockable: false, hitsRagdoll: true, kind: 'melee', fx: 'devastation', name: 'Devastation' });
          if (r === 'hit') sim.landed(f, 'skill');
          sim.fx('devastation', e.x, 2, e.z, {});
        } else {
          sim.projectile(f, { x: f.x + f.fx * 2, z: f.z + f.fz * 2, y: 3.2, vx: f.fx * 140, vz: f.fz * 140, r: 1.8, life: 40 / 140, kind: 'blast', counted: true,
            hit: { dmg: 35, ragdoll: 1.6, kb: 50, up: 12, blockable: true, blockedDmg: 8, guard: 100, kind: 'ranged', counterable: false, name: 'Devastation' } });
        }
      } }),
    S({ id: 'phantom_frenzy', name: 'Phantom Frenzy', key: 'a4', windup: 0.2, dur: 1.5, cd: 17, range: 14, anim: 'frenzy', threat: 1.2,
      start(sim, f, a) { f.iframes = Math.max(f.iframes, 1.5); a.data.target = sim.nearestHostile(f, 14); a.data.n = 0; },
      tick(sim, f, a) {
        const e = a.data.target;
        if (!e || e.dead) return;
        if (a.t >= 0.2 && a.data.n === 0) { f.x = e.x - f.fx * 2.4; f.z = e.z - f.fz * 2.4; sim.fx('teleport', f.x, 2, f.z, {}); sim.attempt(f, 'skill'); }
        while (a.data.n < 8 && a.t >= 0.25 + a.data.n * 0.12) {
          const last = a.data.n === 7;
          const r = sim.applyHit(f, e, { dmg: 5.1, stun: last ? 0 : 0.5, ragdoll: last ? 1.2 : 0, kb: last ? 30 : 1, blockable: false, hitsRagdoll: true, kind: 'ranged', counterable: false, fx: 'gunshot', name: 'Phantom Frenzy' });
          if (r === 'hit' && a.data.n === 0) sim.landed(f, 'skill');
          a.data.n++;
        }
      } }),
  ];

  // Bot skills (original archetypes, genre powers)
  const BOT_SKILLS = {
    rapid_fists: S({ name: 'Rapid Fists', windup: 0.3, dur: 1.2, cd: 9, range: 6, anim: 'rapid', threat: 1.0,
      tick(sim, f, a) {
        a.data.n = a.data.n || 0;
        while (a.data.n < 7 && a.t >= 0.3 + a.data.n * 0.12) {
          const last = a.data.n === 6;
          sim.arc(f, 6, 0.5, last ? { dmg: 3, ragdoll: 0.8, kb: 30, up: 6, kind: 'melee', name: 'Rapid Fists' } : { dmg: 1.6, stun: 0.35, kb: 2, kind: 'melee', guard: 8, name: 'Rapid Fists' }, null, 2);
          a.data.n++;
        }
      } }),
    shove: S({ name: 'Shove', windup: 0.28, dur: 0.7, cd: 8, range: 5.5, anim: 'shove',
      fire(sim, f) { sim.arc(f, 5.5, 0.4, { dmg: 6, ragdoll: 1.0, kb: 40, up: 6, kind: 'melee', guard: 30, name: 'Shove' }, null, 2); } }),
    uppercut: S({ name: 'Uppercut', windup: 0.3, dur: 0.8, cd: 12, range: 5, anim: 'uppercut',
      fire(sim, f) { sim.arc(f, 5, 0.4, { dmg: 8, ragdoll: 1.2, kb: 5, up: 32, kind: 'melee', guard: 30, name: 'Uppercut' }, null, 1); } }),
    meteor_fist: S({ name: 'Meteor Fist', windup: 0.8, dur: 1.6, cd: 0, range: 32, anim: 'beam', attackKind: 'beam', threat: 0.95, ult: true,
      fire(sim, f) { sim.line(f, 32, 2.6, { dmg: 22, ragdoll: 1.6, kb: 50, up: 10, kind: 'beam', counterable: false, name: 'Meteor Fist' }); sim.fx('shockline', f.x, 1, f.z, { dx: f.fx, dz: f.fz, len: 32, color: 0xffb020 }); } }),

    flame_blast: S({ name: 'Flame Blast', windup: 0.35, dur: 0.8, cd: 6, range: 40, anim: 'cast', attackKind: 'ranged', token: 'ranged', threat: 0.4,
      fire(sim, f) { sim.projectile(f, { x: f.x + f.fx * 2, z: f.z + f.fz * 2, y: 3.2, vx: f.fx * 65, vz: f.fz * 65, r: 1.2, life: 40 / 65, kind: 'fireball',
        hit: { dmg: 9, ragdoll: 0.8, kb: 25, up: 6, kind: 'ranged', counterable: false, guard: 25, name: 'Flame Blast' } }); } }),
    rocket_dash: S({ name: 'Rocket Dash', windup: 0.15, dur: 0.7, cd: 9, range: 25, anim: 'charge', threat: 0.5,
      tick(sim, f, a) {
        if (a.data.done || a.t < 0.15) return;
        if (a.t < 0.5) {
          f.vx = f.fx * 72; f.vz = f.fz * 72;
          const e = sim.firstInFront(f, 3, 0.5);
          if (e) { a.data.done = true; f.vx = f.vz = 0; sim.applyHit(f, e, { dmg: 7, ragdoll: 1.0, kb: 35, up: 6, kind: 'charge', guard: 30, name: 'Rocket Dash' }); }
        } else { a.data.done = true; f.vx = f.vz = 0; }
      } }),
    overheat: S({ name: 'Overheat', windup: 0.5, dur: 1.0, cd: 14, range: 6.5, anim: 'burst', threat: 0.6,
      fire(sim, f) { sim.aoe(f, f.x, f.z, 6.5, { dmg: 10, ragdoll: 0.9, kb: 30, up: 8, kind: 'melee', guard: 40, name: 'Overheat' }, null); sim.fx('fireburst', f.x, 2, f.z, { r: 6.5 }); } }),
    incinerate: S({ name: 'Incinerate', windup: 1.0, dur: 2.0, cd: 0, range: 45, anim: 'beam', attackKind: 'beam', threat: 1.15, ult: true,
      fire(sim, f) { sim.line(f, 45, 2.2, { dmg: 24, ragdoll: 1.2, kb: 40, kind: 'beam', counterable: false, name: 'Incinerate' }); sim.fx('beam', f.x, 3, f.z, { dx: f.fx, dz: f.fz, len: 45, color: 0xff6020 }); } }),

    flash_strike: S({ name: 'Flash Strike', windup: 0.22, dur: 0.6, cd: 7, range: 14, anim: 'dashslash', threat: 0.4,
      tick(sim, f, a) {
        if (a.data.done || a.t < 0.22) return;
        if (a.t < 0.4) {
          f.vx = f.fx * 90; f.vz = f.fz * 90; f.iframes = Math.max(f.iframes, 0.05);
          const e = sim.firstInFront(f, 2.6, 0.4);
          if (e) { a.data.done = true; sim.applyHit(f, e, { dmg: 7, stun: 0.8, kb: 4, kind: 'melee', guard: 25, name: 'Flash Strike' }); }
        } else { a.data.done = true; f.vx = f.vz = 0; }
      } }),
    shuriken_fan: S({ name: 'Shuriken Fan', windup: 0.25, dur: 0.6, cd: 6, range: 38, anim: 'throw', attackKind: 'ranged', token: 'ranged', threat: 0.3,
      fire(sim, f) {
        for (const ang of [-0.2, 0, 0.2]) {
          const dx = f.fx * Math.cos(ang) - f.fz * Math.sin(ang), dz = f.fz * Math.cos(ang) + f.fx * Math.sin(ang);
          sim.projectile(f, { x: f.x + dx, z: f.z + dz, y: 3.2, vx: dx * 90, vz: dz * 90, r: 0.6, life: 38 / 90, kind: 'shuriken',
            hit: { dmg: 3.5, stun: 0.3, kb: 3, kind: 'ranged', counterable: false, guard: 8, name: 'Shuriken' } });
        }
      } }),
    shadow_step: S({ name: 'Shadow Step', windup: 0.1, dur: 0.45, cd: 11, range: 25, anim: 'vanish', attackKind: null, token: 'dash',
      fire(sim, f) {
        const t = sim.nearestHostile(f, 25);
        if (!t) return;
        sim.fx('smoke', f.x, 2, f.z, {});
        f.x = t.x - t.fx * 3; f.z = t.z - t.fz * 3; f.fx = t.fx; f.fz = t.fz;
        sim.fx('smoke', f.x, 2, f.z, {});
      } }),
    thousand_cuts: S({ name: 'Thousand Cuts', windup: 0.6, dur: 1.6, cd: 0, range: 16, anim: 'frenzy', threat: 1.4, ult: true,
      start(sim, f, a) { a.data.t = sim.nearestHostile(f, 16); a.data.n = 0; },
      tick(sim, f, a) {
        const e = a.data.t;
        if (!e || e.dead || a.t < 0.6) return;
        if (a.data.n === 0) { f.x = e.x - f.fx * 2; f.z = e.z - f.fz * 2; }
        while (a.data.n < 10 && a.t >= 0.6 + a.data.n * 0.08) {
          const last = a.data.n === 9;
          sim.applyHit(f, e, { dmg: 2, stun: last ? 0 : 0.4, ragdoll: last ? 1.0 : 0, kb: last ? 30 : 1, kind: 'melee', guard: 12, name: 'Thousand Cuts' });
          a.data.n++;
        }
      } }),

    debris_throw: S({ name: 'Debris Throw', windup: 0.45, dur: 0.9, cd: 7, range: 45, anim: 'cast', attackKind: 'ranged', token: 'ranged', threat: 0.5,
      fire(sim, f) { sim.projectile(f, { x: f.x + f.fx * 2, z: f.z + f.fz * 2, y: 4.5, vx: f.fx * 55, vz: f.fz * 55, r: 2.2, life: 45 / 55, kind: 'debris',
        hit: { dmg: 11, ragdoll: 1.0, kb: 30, up: 8, kind: 'ranged', counterable: false, guard: 35, name: 'Debris' } }); } }),
    force_push: S({ name: 'Force Push', windup: 0.35, dur: 0.8, cd: 10, range: 10, anim: 'push', threat: 0.45,
      fire(sim, f) { sim.arc(f, 10, 0.5, { dmg: 8, ragdoll: 1.0, kb: 50, up: 8, kind: 'melee', counterable: false, guard: 35, name: 'Force Push' }, null, 4); sim.fx('wave', f.x, 2, f.z, { dx: f.fx, dz: f.fz, color: 0x60ff9a }); } }),
    lift_slam: S({ name: 'Lift & Slam', windup: 0.4, dur: 1.5, cd: 14, range: 18, anim: 'lift', attackKind: 'grab', threat: 0.5,
      fire(sim, f, a) {
        const e = sim.firstInFront(f, 18, 0.85);
        if (e && e.iframes <= 0 && e.spawnShield <= 0 && !e.dead && e.counterStance <= 0) {
          a.data.e = e; e.stun = Math.max(e.stun, 1.0); e.action = null; e.blockHeld = false; e.lifted = 0.8;
        }
      },
      tick(sim, f, a) {
        const e = a.data.e;
        if (!e || a.data.done) return;
        if (a.t < 1.2) { e.y = Math.min(8, e.y + 20 * DT); e.vy = 0; e.vx = e.vz = 0; e.stun = Math.max(e.stun, 0.2); }
        else { a.data.done = true; e.y = 0; e.lifted = 0; sim.applyHit(f, e, { dmg: 12, ragdoll: 1.0, kb: 6, blockable: false, hitsRagdoll: true, kind: 'grab', counterable: false, name: 'Lift & Slam' }); sim.fx('crater', e.x, 0, e.z, { r: 4 }); }
      } }),
    gravity_well: S({ name: 'Gravity Well', windup: 0.8, dur: 2.2, cd: 0, range: 20, anim: 'lift', attackKind: 'beam', threat: 1.9, ult: true,
      fire(sim, f, a) { a.data.cx = f.x + f.fx * 10; a.data.cz = f.z + f.fz * 10; sim.fx('well', a.data.cx, 2, a.data.cz, { r: 12 }); },
      tick(sim, f, a) {
        if (a.t < 0.8 || a.data.done) return;
        for (const e of sim.fighters) if (sim.canHit(f, e) && !e.dead && e.iframes <= 0) {
          const dx = a.data.cx - e.x, dz = a.data.cz - e.z, d = hyp(dx, dz);
          if (d < 14 && d > 0.5) { e.x += dx / d * 14 * DT; e.z += dz / d * 14 * DT; }
        }
        if (a.t >= 2.0) { a.data.done = true; sim.aoe(f, a.data.cx, a.data.cz, 8, { dmg: 20, ragdoll: 1.2, kb: 30, up: 14, kind: 'beam', counterable: false, name: 'Gravity Well' }, null); }
      } }),

    crescent_slash: S({ name: 'Crescent Slash', windup: 0.3, dur: 0.7, cd: 6, range: 34, anim: 'slash', attackKind: 'ranged', token: 'ranged', threat: 0.4,
      fire(sim, f) { sim.projectile(f, { x: f.x + f.fx * 2, z: f.z + f.fz * 2, y: 3, vx: f.fx * 80, vz: f.fz * 80, r: 1.4, life: 34 / 80, kind: 'crescent',
        hit: { dmg: 8, stun: 0.6, kb: 6, kind: 'ranged', counterable: false, guard: 25, name: 'Crescent Slash' } }); } }),
    lunge: S({ name: 'Lunge', windup: 0.2, dur: 0.7, cd: 8, range: 16, anim: 'charge', threat: 0.45,
      tick(sim, f, a) {
        if (a.data.done || a.t < 0.2) return;
        if (a.t < 0.45) {
          f.vx = f.fx * 60; f.vz = f.fz * 60;
          const e = sim.firstInFront(f, 3, 0.5);
          if (e) { a.data.done = true; f.vx = f.vz = 0; sim.applyHit(f, e, { dmg: 9, ragdoll: 0.9, kb: 30, kind: 'charge', guard: 30, name: 'Lunge' }); }
        } else { a.data.done = true; f.vx = f.vz = 0; }
      } }),
    whirlwind: S({ name: 'Whirlwind', windup: 0.3, dur: 1.0, cd: 12, range: 6, anim: 'spin', threat: 0.9,
      tick(sim, f, a) {
        a.data.n = a.data.n || 0;
        while (a.data.n < 4 && a.t >= 0.3 + a.data.n * 0.15) {
          const last = a.data.n === 3;
          sim.aoe(f, f.x, f.z, 6, last ? { dmg: 2.5, ragdoll: 0.9, kb: 30, kind: 'melee', guard: 15, name: 'Whirlwind' } : { dmg: 2.5, stun: 0.4, kb: 2, kind: 'melee', guard: 15, name: 'Whirlwind' }, null);
          a.data.n++;
        }
      } }),
    myriad_edges: S({ name: 'Myriad Edges', windup: 0.8, dur: 2.0, cd: 0, range: 12, anim: 'spin', threat: 1.8, ult: true,
      tick(sim, f, a) {
        a.data.n = a.data.n || 0;
        while (a.data.n < 6 && a.t >= 0.8 + a.data.n * 0.16) {
          const last = a.data.n === 5;
          sim.aoe(f, f.x, f.z, 12, { dmg: 4, stun: last ? 0 : 0.4, ragdoll: last ? 1.2 : 0, kb: last ? 35 : 1, kind: 'melee', guard: 20, name: 'Myriad Edges' }, null);
          if (a.data.n === 0) sim.fx('slashes', f.x, 2, f.z, { r: 12 });
          a.data.n++;
        }
      } }),

    flowing_counter: S({ name: 'Flowing Counter', windup: 0, dur: 0.95, cd: 12, range: 6, anim: 'counter', attackKind: null, token: 'counter',
      start(sim, f) { f.counterStance = 0.85; f.counterKind = 'palm'; } }),
    palm_strike: S({ name: 'Palm Strike', windup: 0.28, dur: 0.7, cd: 7, range: 6, anim: 'shove',
      fire(sim, f) { sim.arc(f, 6, 0.45, { dmg: 8, ragdoll: 0.9, kb: 42, up: 6, kind: 'melee', guard: 30, name: 'Palm Strike' }, null, 2); } }),
    stone_skin: S({ name: 'Stone Skin', windup: 0.1, dur: 0.4, cd: 18, range: 30, anim: 'flex', attackKind: null, token: 'buff',
      fire(sim, f) { f.armor = 4; sim.fx('armor', f.x, 2, f.z, {}); } }),
    earth_splitter: S({ name: 'Earth Splitter', windup: 0.9, dur: 1.6, cd: 0, range: 34, anim: 'slam', attackKind: 'beam', threat: 1.05, ult: true,
      fire(sim, f) { sim.line(f, 34, 3, { dmg: 20, ragdoll: 1.4, kb: 20, up: 20, kind: 'beam', counterable: false, name: 'Earth Splitter' }); sim.fx('shockline', f.x, 1, f.z, { dx: f.fx, dz: f.fz, len: 34, color: 0xc08040 }); } }),
  };

  const KITS = {
    hero: { name: 'Undying Hero (AI)', label: 'AI', hp: 100, walk: 16, scale: 1, m1: { windup: 0.12, range: 5.5, dmg: 3.2, fin: 4.6, total: 0.3 },
      skills: HERO_SKILLS, awakened: HERO_AWAKENED, ult: 'awaken', colors: { skin: 0xd8d2c8, shirt: 0x1d1f24, pants: 0x2b2e35, accent: 0xff3344 } },
    bruiser: { name: 'Heavy Fist', hp: 110, walk: 15, scale: 1.08, m1: { windup: 0.2, range: 5.2, dmg: 3, fin: 4.2, total: 0.38 },
      skills: [BOT_SKILLS.rapid_fists, BOT_SKILLS.shove, BOT_SKILLS.uppercut], ult: BOT_SKILLS.meteor_fist,
      colors: { skin: 0xe0b48a, shirt: 0xd8402a, pants: 0x30343c, accent: 0xffc820 } },
    cyborg: { name: 'Pyro Cyborg', hp: 95, walk: 16, scale: 1, m1: { windup: 0.2, range: 5, dmg: 3, fin: 4.2, total: 0.38 },
      skills: [BOT_SKILLS.flame_blast, BOT_SKILLS.rocket_dash, BOT_SKILLS.overheat], ult: BOT_SKILLS.incinerate,
      colors: { skin: 0xb8bcc4, shirt: 0x50565e, pants: 0x2a2d33, accent: 0xff7a20 } },
    ninja: { name: 'Shadow Ninja', hp: 90, walk: 18, scale: 0.96, m1: { windup: 0.18, range: 5, dmg: 2.8, fin: 4, total: 0.34 },
      skills: [BOT_SKILLS.flash_strike, BOT_SKILLS.shuriken_fan, BOT_SKILLS.shadow_step], ult: BOT_SKILLS.thousand_cuts,
      colors: { skin: 0xe8c9a6, shirt: 0x2a1f3d, pants: 0x1b1626, accent: 0xb070ff } },
    psychic: { name: 'Mind Bender', hp: 90, walk: 15, scale: 0.94, float: true, m1: { windup: 0.2, range: 5, dmg: 2.6, fin: 3.8, total: 0.38 },
      skills: [BOT_SKILLS.debris_throw, BOT_SKILLS.force_push, BOT_SKILLS.lift_slam], ult: BOT_SKILLS.gravity_well,
      colors: { skin: 0xf0d8c0, shirt: 0x1f6b4a, pants: 0x173a2c, accent: 0x60ff9a } },
    blade: { name: 'Blade Saint', hp: 100, walk: 16, scale: 1, sword: true, m1: { windup: 0.2, range: 5.8, dmg: 3.2, fin: 4.4, total: 0.38 },
      skills: [BOT_SKILLS.crescent_slash, BOT_SKILLS.lunge, BOT_SKILLS.whirlwind], ult: BOT_SKILLS.myriad_edges,
      colors: { skin: 0xead2b4, shirt: 0xe8eef6, pants: 0x2e4a78, accent: 0x6fd0ff } },
    monk: { name: 'Iron Monk', hp: 120, walk: 15, scale: 1.04, m1: { windup: 0.2, range: 5, dmg: 3, fin: 4.2, total: 0.38 },
      skills: [BOT_SKILLS.flowing_counter, BOT_SKILLS.palm_strike, BOT_SKILLS.stone_skin], ult: BOT_SKILLS.earth_splitter,
      counterSlot: 1, colors: { skin: 0xc89870, shirt: 0xe08a20, pants: 0x7a3a18, accent: 0xffe0a0 } },
    champion: { name: 'Arena Champion', hp: 260, walk: 17, scale: 1.35, dmgMul: 1.2, m1: { windup: 0.2, range: 6, dmg: 3.4, fin: 5, total: 0.36 },
      skills: [BOT_SKILLS.rapid_fists, BOT_SKILLS.flame_blast, BOT_SKILLS.flash_strike, BOT_SKILLS.flowing_counter], ult: BOT_SKILLS.meteor_fist,
      counterSlot: 4, colors: { skin: 0xe8c090, shirt: 0xd4af37, pants: 0x3a2a10, accent: 0xfff0a0 } },
  };

  const BOT_PROFILE = {
    // think = decision interval, react = how long an attack must be visible before they respond
    default: { think: 0.24, react: 0.14, block: 0.35, dodge: 0.25, counter: 0.5, evasive: 0.55, skill: 0.45 },
    champion: { think: 0.18, react: 0.1, block: 0.55, dodge: 0.35, counter: 0.6, evasive: 0.8, skill: 0.6 },
    // 'pro' plays like a sweaty player: fast reactions, forward dashes from
    // range (rush), blocks, counters and ragdoll-cancels almost every time.
    // Picked with opts.botProfile = 'pro' (used by the pro duel test).
    pro: { think: 0.1, react: 0.07, block: 0.6, dodge: 0.5, counter: 0.75, evasive: 0.9, skill: 0.6, rush: 0.65 },
  };

  const WAVES = [
    { name: 'Wave 1', bots: ['bruiser', 'ninja', 'cyborg'], tokens: 1, rangedEvery: 3.2 },
    { name: 'Wave 2', bots: ['blade', 'psychic', 'monk', 'bruiser'], tokens: 1, rangedEvery: 3.0 },
    { name: 'Wave 3', bots: ['ninja', 'ninja', 'cyborg', 'blade', 'psychic'], tokens: 1, rangedEvery: 2.8 },
    { name: 'Wave 4', bots: ['bruiser', 'monk', 'blade', 'psychic', 'cyborg', 'ninja'], tokens: 1, rangedEvery: 2.6 },
    { name: 'Boss', bots: ['champion', 'ninja', 'cyborg'], tokens: 1, rangedEvery: 2.6 },
  ];

  // Difficulty presets. Normal is the gauntlet the AI has to clear on every
  // seed; Hard is the stress test (full-strength bots, bigger boss squad).
  const DIFFICULTY = {
    normal: { botScale: 0.85, botDmg: 0.85, waves: WAVES.slice(0, 4).concat([{ name: 'Boss', bots: ['champion'], tokens: 1, rangedEvery: 2.8 }]) },
    hard: { botScale: 1, botDmg: 1, waves: WAVES },
    brutal: { botScale: 1.15, botDmg: 1.1, waves: WAVES.map(w => Object.assign({}, w, { tokens: w.tokens + 1 })) },
  };

  const ATTACK_TOKENS = { m1: true, skill: true, ranged: true, ult: true, grab: true, beam: true };

  function emptyIntent() {
    return { mx: 0, mz: 0, sprint: false, jump: false, lookX: null, lookZ: null, face: false,
             m1: false, block: false, dash: null, skill: null, ult: false, evasive: false };
  }

  /* ------------------------------------------------------------- FIGHTER */
  let NEXT_ID = 1;
  class Fighter {
    constructor(kitId, team, x, z) {
      this.id = NEXT_ID++;
      this.kitId = kitId;
      this.kit = KITS[kitId];
      this.name = this.kit.name;
      this.team = team;
      this.x = x; this.y = 0; this.z = z;
      this.vx = 0; this.vy = 0; this.vz = 0;
      this.fx = 0; this.fz = -1;
      this.radius = 1.4 * this.kit.scale;
      this.hp = this.kit.hp; this.maxHp = this.kit.hp;
      this.dead = false; this.deadT = 0;
      this.action = null;
      this.stun = 0; this.ragdoll = 0; this.iframes = 0; this.armor = 0; this.spawnShield = 0; this.lifted = 0;
      this.blockHeld = false; this.guard = 100;
      this.counterStance = 0; this.counterKind = null;
      this.cds = {};
      this.ult = 0; this.awakened = 0; this.revived = false;
      this.m1Chain = 0; this.lastM1 = -9;
      this.evasiveT = -9; this.sideDashT = -9; this.dashT = -9;
      this.intent = emptyIntent();
      this.controller = null;
      this.stats = { dealt: 0, taken: 0, kills: 0 };
      this.lastHitBy = null; this.lastHitT = -9; this.actionAt = -9;
      this.flash = 0;
      this.grounded = true;
    }
    get facingYaw() { return Math.atan2(this.fx, this.fz); }
  }

  /* ----------------------------------------------------------------- SIM */
  class Sim {
    constructor(opts = {}) {
      this.opts = Object.assign({ seed: 1, mode: 'gauntlet', latency: 0, botScale: 1, waves: WAVES, interWave: 4, heal: 100, friendlyFire: true }, opts);
      this.rng = makeRng(this.opts.seed);
      this.time = 0;
      this.tick = 0;
      this.latency = this.opts.latency;
      this.fighters = [];
      this.projectiles = [];
      this.events = [];
      this.feed = [];
      this.nextProjId = 1;
      this.nextFighterId = 0;
      this.result = null;
      this.metrics = { m1: { a: 0, h: 0 }, skill: { a: 0, h: 0 }, proj: { a: 0, h: 0 }, wallCombos: 0, revives: 0, countersLanded: 0, damageTaken: 0, takenBy: {} };
      this.director = new Director(this);
      this.agent = null;
      this.timeScale = 1;
    }

    hostile(a, b) { return a !== b && a.team !== b.team; }
    // TSB is free-for-all: with friendly fire on, bot attacks also hurt other bots
    canHit(a, b) { return a !== b && (a.team !== b.team || !!this.opts.friendlyFire); }

    add(kitId, team, x, z, controller) {
      const f = new Fighter(kitId, team, x, z);
      f.id = ++this.nextFighterId;          // per-match ids keep every seed reproducible
      f.controller = controller || null;
      if (controller && controller.attach) controller.attach(this, f);
      this.fighters.push(f);
      return f;
    }

    ready(f, key) { return this.time >= (f.cds[key] || -1e9); }
    spend(f, key, cd) { f.cds[key] = this.time + cd; }

    fx(type, x, y, z, data) { this.events.push(Object.assign({ type, x, y, z, t: this.time }, data)); }
    log(text, kind) { this.feed.push({ t: this.time, text, kind: kind || 'info' }); if (this.feed.length > 40) this.feed.shift(); }
    drainEvents() { const e = this.events; this.events = []; return e; }

    attempt(f, cat) { if (f === this.agent) this.metrics[cat].a++; }
    landed(f, cat) { if (f === this.agent) this.metrics[cat].h++; }

    nearestHostile(f, maxD) {
      let best = null, bd = maxD;
      for (const e of this.fighters) {
        if (!this.hostile(f, e) || e.dead) continue;
        const d = hyp(e.x - f.x, e.z - f.z);
        if (d < bd) { bd = d; best = e; }
      }
      return best;
    }

    firstInFront(f, range, cosMin) {
      let best = null, bd = range + 1;
      for (const e of this.fighters) {
        if (!this.canHit(f, e) || e.dead) continue;
        const dx = e.x - f.x, dz = e.z - f.z, d = hyp(dx, dz);
        if (d > range + e.radius || d < 1e-3) continue;
        if ((dx * f.fx + dz * f.fz) / d < cosMin && d > e.radius + 0.6) continue;
        if (d < bd) { bd = d; best = e; }
      }
      return best;
    }

    // melee arc in front of f
    arc(f, range, cosMin, hit, cat, maxTargets) {
      const list = [];
      for (const e of this.fighters) {
        if (!this.canHit(f, e) || e.dead) continue;
        const dx = e.x - f.x, dz = e.z - f.z, d = hyp(dx, dz);
        if (d > range + e.radius) continue;
        if (d > e.radius + 0.5 && (dx * f.fx + dz * f.fz) / d < cosMin) continue;
        if (Math.abs(e.y - f.y) > 6) continue;
        list.push([d, e]);
      }
      list.sort((a, b) => a[0] - b[0]);
      if (cat) this.attempt(f, cat);
      let landed = false;
      const hits = [];
      for (const [, e] of list.slice(0, maxTargets || 3)) {
        const r = this.applyHit(f, e, hit);
        if (r === 'hit' || r === 'blocked') { landed = true; hits.push(e); }
      }
      if (cat && landed) this.landed(f, cat);
      return hits;
    }

    aoe(f, cx, cz, radius, hit, cat) {
      const list = [];
      for (const e of this.fighters) {
        if (!this.canHit(f, e) || e.dead) continue;
        const d = hyp(e.x - cx, e.z - cz);
        if (d <= radius + e.radius && Math.abs(e.y - f.y) < 8) list.push([d, e]);
      }
      list.sort((a, b) => a[0] - b[0]);
      if (cat) this.attempt(f, cat);
      const hits = [];
      for (const [, e] of list) {
        const h = Object.assign({}, hit, { dirX: e.x - cx, dirZ: e.z - cz });
        const r = this.applyHit(f, e, h);
        if (r === 'hit' || r === 'blocked') hits.push(e);
      }
      if (cat && hits.length) this.landed(f, cat);
      return hits;
    }

    line(f, len, width, hit) {
      const hits = [];
      for (const e of this.fighters) {
        if (!this.canHit(f, e) || e.dead) continue;
        const dx = e.x - f.x, dz = e.z - f.z;
        const along = dx * f.fx + dz * f.fz;
        if (along < 0 || along > len) continue;
        const perp = Math.abs(-f.fz * dx + f.fx * dz);
        if (perp <= width + e.radius) {
          const r = this.applyHit(f, e, Object.assign({ dirX: f.fx, dirZ: f.fz }, hit));
          if (r === 'hit' || r === 'blocked') hits.push(e);
        }
      }
      return hits;
    }

    projectile(f, p) {
      p.id = this.nextProjId++;
      p.owner = f;
      p.age = 0;
      this.projectiles.push(p);
      if (f === this.agent && (p.kind === 'bullet' || p.counted)) { this.metrics.proj.a++; }
      return p;
    }

    applyHit(att, tgt, h) {
      if (tgt.dead || tgt.spawnShield > 0) return 'none';
      if (tgt.iframes > 0) { this.fx('miss', tgt.x, 3, tgt.z, {}); return 'evaded'; }
      if (tgt.ragdoll > 0 && !h.hitsRagdoll) return 'none';
      let dirX = h.dirX != null ? h.dirX : tgt.x - att.x;
      let dirZ = h.dirZ != null ? h.dirZ : tgt.z - att.z;
      const dl = hyp(dirX, dirZ) || 1; dirX /= dl; dirZ /= dl;
      const kind = h.kind || 'melee';
      // counters
      if (tgt.counterStance > 0 && h.counterable !== false && (kind === 'melee' || kind === 'charge')) {
        this.triggerCounter(tgt, att);
        return 'countered';
      }
      const facingAtt = -(tgt.fx * dirX + tgt.fz * dirZ) > 0.05;
      const blocked = tgt.blockHeld && h.blockable !== false && tgt.stun <= 0 && tgt.ragdoll <= 0 && facingAtt;
      let dmg = h.dmg || 0;
      const mul = (att.kit.dmgMul || 1) * (att.awakened > 0 ? 1.15 : 1) * (att.team === 'bots' ? (this.opts.botDmg || 1) : 1);
      if (blocked) {
        dmg = (h.blockedDmg || 0) * mul;
        tgt.guard -= h.guard != null ? h.guard : (h.dmg || 0) * 3;
        this.fx('block', tgt.x - dirX, 3, tgt.z - dirZ, {});
        if (h.ragdollBlocker) {
          tgt.blockHeld = false; tgt.ragdoll = Math.max(tgt.ragdoll, 1.0);
          tgt.vx = dirX * 30; tgt.vz = dirZ * 30; tgt.vy = 8; tgt.action = null;
        } else if (tgt.guard <= 0) {
          tgt.guard = 100; tgt.blockHeld = false; tgt.stun = 1.3; tgt.action = null;
          this.fx('guardbreak', tgt.x, 3, tgt.z, {});
          this.log(`${att.name} broke ${tgt.name}'s guard`, 'guard');
        } else {
          tgt.vx += dirX * 4; tgt.vz += dirZ * 4;
        }
        if (dmg > 0) this.damage(att, tgt, dmg, h, true);
        return 'blocked';
      }
      if (tgt.armor > 0) dmg *= 0.5;
      dmg *= mul;
      // TSB: 0.5 s of stun immunity after getting up (opts.getupImmunity);
      // a forward dash or a downslam goes through it
      const immune = tgt.immuneUntil > this.time && h.name !== 'Dash' && h.name !== 'Downslam';
      const armorHold = (tgt.armor > 0 && !h.ragdoll) || immune;
      if (!armorHold) {
        if (!(tgt.action && tgt.action.def && tgt.action.def.hyperArmor)) { tgt.action = null; }
        tgt.counterStance = 0;
        tgt.blockHeld = false;
        const trueSlam = h.name === 'Downslam' && tgt.stun > 0;
        if (h.stun) tgt.stun = Math.max(tgt.stun, h.stun);
        if (h.ragdoll) {
          if (trueSlam) tgt.noCancelUntil = this.time + h.ragdoll;
          tgt.ragdoll = Math.max(tgt.ragdoll, h.ragdoll);
          tgt.stun = 0;
          tgt.vx = dirX * (h.kb || 0); tgt.vz = dirZ * (h.kb || 0);
          tgt.vy = h.up || 0;
          if (tgt.vy > 0) tgt.grounded = false;
        } else if (h.kb) {
          tgt.vx = dirX * h.kb * 0.35; tgt.vz = dirZ * h.kb * 0.35;
        }
      }
      tgt.flash = 0.12;
      tgt.lastHitBy = att; tgt.lastHitT = this.time;
      this.fx('hit', tgt.x, 3 + tgt.y, tgt.z, { dmg, fx: h.fx || kind, team: att.team, big: dmg >= 8 });
      this.damage(att, tgt, dmg, h, false);
      return 'hit';
    }

    damage(att, tgt, dmg, h, blocked) {
      if (dmg <= 0 || tgt.dead) return;
      tgt.hp -= dmg;
      att.stats.dealt += dmg; tgt.stats.taken += dmg;
      if (tgt === this.agent) {
        this.metrics.damageTaken += dmg;
        const k = (h && h.name ? h.name : 'hit') + (blocked ? ' (blocked)' : '');
        this.metrics.takenBy[k] = (this.metrics.takenBy[k] || 0) + dmg;
      }
      if (att.awakened <= 0) att.ult = Math.min(100, att.ult + dmg * 1.1);
      if (tgt.awakened <= 0) tgt.ult = Math.min(100, tgt.ult + dmg * 0.6);
      this.fx('dmg', tgt.x, 6 + tgt.y, tgt.z, { dmg, blocked, team: att.team });
      if (tgt.hp <= 0) this.kill(tgt, att, h);
    }

    kill(tgt, att, h) {
      if (tgt.kitId === 'hero' && tgt.awakened > 0 && !tgt.revived) {
        // Death awakening: the body reassembles once per life
        tgt.revived = true;
        tgt.hp = tgt.maxHp; tgt.ragdoll = 0; tgt.stun = 0; tgt.iframes = 1.6; tgt.action = null;
        if (tgt === this.agent) this.metrics.revives++;
        this.fx('revive', tgt.x, 0, tgt.z, { r: 10 });
        this.log('UNDYING: the AI reassembled itself', 'revive');
        this.aoe(tgt, tgt.x, tgt.z, 10, { dmg: 25, ragdoll: 1.4, kb: 40, up: 18, blockable: false, hitsRagdoll: true, kind: 'melee', counterable: false, name: 'Death Awakening' }, null);
        return;
      }
      tgt.hp = 0; tgt.dead = true; tgt.deadT = this.time; tgt.action = null; tgt.blockHeld = false;
      tgt.ragdoll = 99;
      att.stats.kills++;
      if (tgt.team === 'bots') this.director.killed++;
      this.fx('kill', tgt.x, 3, tgt.z, { team: tgt.team });
      this.log(`${att.name} ⟶ ${tgt.name}${h && h.name ? ' (' + h.name + ')' : ''}`, tgt === this.agent ? 'death' : 'kill');
    }

    triggerCounter(def, att) {
      def.counterStance = 0;
      if (def === this.agent) this.metrics.countersLanded++;
      this.fx('counter', def.x, 3, def.z, {});
      this.log(`${def.name} countered ${att.name}`, 'counter');
      att.action = null; att.stun = Math.max(att.stun, 0.6);
      if (def.counterKind === 'crossfire') {
        def.action = { def: COUNTER_FOLLOW, t: 0, data: { e: att }, kind: 'skill' };
        def.iframes = Math.max(def.iframes, 1.6);
      } else {
        def.action = { def: PALM_COUNTER, t: 0, data: { e: att }, kind: 'skill' };
        def.iframes = Math.max(def.iframes, 0.5);
      }
    }

    // nearest wall direction around a point (8 rays vs boxes)
    wallProbe(x, z, len) {
      let best = 99, bx = 0, bz = 0;
      for (let i = 0; i < 8; i++) {
        const a = (i / 8) * Math.PI * 2;
        const dx = Math.cos(a), dz = Math.sin(a);
        for (const b of MAP.boxes) {
          const t = rayBox(x, z, dx, dz, b);
          if (t != null && t < best && t <= len) { best = t; bx = dx; bz = dz; }
        }
      }
      return best < 99 ? { x: bx, z: bz, dist: best } : null;
    }

    actionToken(f) {
      if (f.dead) return null;
      if (f.counterStance > 0) return 'counter';
      if (this.time - f.evasiveT < 0.3) return 'evasive';
      const a = f.action;
      if (a) {
        if (a.kind === 'm1') return 'm1';
        if (a.kind === 'dash') return a.dir === 'left' || a.dir === 'right' ? 'side' : 'dash';
        if (a.kind === 'skill' || a.kind === 'ult') {
          const d = a.def;
          if (d.ult) return d.attackKind === 'beam' ? 'beam' : 'ult';
          if (d.token) return d.token;
          return 'skill';
        }
      }
      if (f.blockHeld) return 'block';
      return null;
    }

    threatOf(f) {
      const a = f.action;
      if (!a || f.dead) return null;
      if (a.kind === 'm1') return a.t < f.kit.m1.windup + 0.08 ? { kind: 'melee', range: f.kit.m1.range + 1 } : null;
      if (a.kind === 'skill' || a.kind === 'ult') {
        const d = a.def;
        if (!d.attackKind) return null;
        const until = d.threat != null ? d.threat : d.windup + 0.15;
        if (a.t > until) return null;
        let kind = d.attackKind;
        if (d.ult && kind === 'melee') kind = 'ult';
        return { kind, range: d.range };
      }
      return null;
    }

    snapshotFor(f) {
      const others = [];
      for (const e of this.fighters) {
        if (e === f || !this.hostile(f, e)) continue;
        if (e.dead && this.time - e.deadT > 1) continue;
        const d = hyp(e.x - f.x, e.z - f.z);
        if (d > 220) continue;
        const th = this.threatOf(e);
        const o = {
          id: e.id, name: e.name, class: e.kitId, isPlayer: e.team === 'player', targetable: true,
          pos: { x: e.x, y: e.y + 3, z: e.z }, vel: { x: e.vx, y: e.vy, z: e.vz }, look: { x: e.fx, z: e.fz },
          hp: Math.max(0, e.hp), maxHp: e.maxHp, dead: e.dead,
          action: this.actionToken(e), attacking: !!th, blocking: e.blockHeld,
          ragdolled: e.ragdoll > 0, stunned: e.stun > 0, countering: e.counterStance > 0, awakened: e.awakened > 0,
          recovering: !!(e.action && !th && e.action.kind !== 'dash' && e.action.kind !== 'm1' && e.counterStance <= 0),
        };
        if (th) { o.attackKind = th.kind; o.attackRange = th.range; }
        if (d < 30) {
          const w = this.wallProbe(e.x, e.z, 18);
          if (w) { o.wallDir = { x: w.x, z: w.z }; o.wallDist = w.dist; }
        }
        others.push(o);
      }
      const projectiles = [];
      for (const p of this.projectiles) {
        if (!this.hostile(f, p.owner)) continue;
        if (hyp(p.x - f.x, p.z - f.z) > 60) continue;
        projectiles.push({ id: p.id, pos: { x: p.x, y: p.y, z: p.z }, vel: { x: p.vx, y: 0, z: p.vz }, radius: p.r });
      }
      return {
        t: this.time, ping: this.latency,
        self: { id: f.id, pos: { x: f.x, y: f.y + 3, z: f.z }, vel: { x: f.vx, y: f.vy, z: f.vz }, look: { x: f.fx, z: f.fz },
                hp: Math.max(0, f.hp), maxHp: f.maxHp, ult: f.ult, awakened: f.awakened > 0,
                stunned: f.stun > 0, ragdolled: f.ragdoll > 0, busy: !!f.action, busyKnown: this.opts.confirmMoves !== false, actionAt: f.actionAt,
                blocking: f.blockHeld, dead: f.dead },
        others, projectiles,
      };
    }

    /* ----------------------------------------------------------- stepping */
    step() {
      const dt = DT;
      this.time += dt;
      this.tick++;
      this.director.update(dt);
      for (const f of this.fighters) if (f.controller && !f.dead) f.controller.think(this, f, dt);
      for (const f of this.fighters) this.stepFighter(f, dt);
      this.physics(dt);
      this.stepProjectiles(dt);
      // remove long-dead bots
      this.fighters = this.fighters.filter(f => !(f.dead && f !== this.agent && this.time - f.deadT > 4));
    }

    stepFighter(f, dt) {
      const it = f.intent;
      f.stun = Math.max(0, f.stun - dt);
      f.iframes = Math.max(0, f.iframes - dt);
      f.armor = Math.max(0, f.armor - dt);
      f.spawnShield = Math.max(0, f.spawnShield - dt);
      f.flash = Math.max(0, f.flash - dt);
      f.counterStance = Math.max(0, f.counterStance - dt);
      if (f.awakened > 0) { f.awakened = Math.max(0, f.awakened - dt); if (f.awakened === 0) this.log('Awakening ended', 'info'); }
      if (!f.blockHeld) f.guard = Math.min(100, f.guard + 18 * dt);
      // slow out-of-combat regeneration (5 s without taking damage)
      if (!f.dead && this.time - f.lastHitT > 5 && f.hp < f.maxHp) f.hp = Math.min(f.maxHp, f.hp + 1 * dt);
      if (f.dead) { this.consume(it); return; }
      if (f.ragdoll > 0) {
        f.blockHeld = false;
        // TSB true downslam: a slam that landed inside the M1 stun can't be cancelled
        if (it.evasive && this.ready(f, 'evasive') && f.ragdoll < 98 && !(f.noCancelUntil > this.time)) {
          this.spend(f, 'evasive', 20);
          f.ragdoll = 0; f.iframes = 0.45; f.evasiveT = this.time;
          f.vx *= 0.1; f.vz *= 0.1; f.vy = Math.max(f.vy, 10);
          this.fx('evasive', f.x, 2, f.z, {});
          this.log(`${f.name} used evasive`, 'evasive');
        } else {
          f.ragdoll -= dt;
          if (f.ragdoll <= 0 && !f.grounded) f.ragdoll = 0.02;
          if (f.ragdoll <= 0) {
            f.ragdoll = 0; f.stun = Math.max(f.stun, 0.12);
            if (this.opts.getupImmunity) f.immuneUntil = this.time + 0.12 + this.opts.getupImmunity;
          }
          this.consume(it); return;
        }
      }
      if (f.stun > 0) { f.blockHeld = false; f.action = null; f.counterStance = 0; this.consume(it); this.brake(f, dt); return; }
      if (f.action) {
        if (it.jump && f.grounded && f.action.kind === 'm1') { f.vy = 32; f.grounded = false; }
        this.runAction(f, dt); this.consume(it); return;
      }

      // free: facing
      if (it.face && it.lookX != null) this.turnTo(f, it.lookX - f.x, it.lookZ - f.z, dt);
      else if (Math.abs(it.mx) + Math.abs(it.mz) > 0.1) this.turnTo(f, it.mx, it.mz, dt);

      // block (hold)
      f.blockHeld = !!it.block;
      // one-shot actions
      if (!f.blockHeld) {
        if (it.ult) this.tryUlt(f);
        if (!f.action && it.skill) this.trySkill(f, it.skill);
        if (!f.action && it.dash) this.tryDash(f, it.dash);
        if (!f.action && it.m1) this.tryM1(f);
      }
      if (f.action) {
        if (it.jump && f.grounded && f.action.kind === 'm1') { f.vy = 32; f.grounded = false; }
        this.consume(it); return;
      }

      // movement
      let speed = f.kit.walk * (it.sprint ? 1.45 : 1);
      if (f.blockHeld) speed = 4;
      const ml = hyp(it.mx, it.mz);
      const mx = ml > 1 ? it.mx / ml : it.mx, mz = ml > 1 ? it.mz / ml : it.mz;
      const k = Math.min(1, 14 * dt);
      f.vx += (mx * speed - f.vx) * k;
      f.vz += (mz * speed - f.vz) * k;
      if (it.jump && f.grounded) { f.vy = 32; f.grounded = false; }
      this.consume(it);
    }

    consume(it) { it.m1 = false; it.dash = null; it.skill = null; it.ult = false; it.evasive = false; it.jump = false; }

    brake(f, dt) { if (f.grounded) { const k = Math.min(1, 10 * dt); f.vx -= f.vx * k; f.vz -= f.vz * k; } }

    turnTo(f, dx, dz, dt) {
      const l = hyp(dx, dz);
      if (l < 1e-4) return;
      const tx = dx / l, tz = dz / l;
      const cur = Math.atan2(f.fx, f.fz), goal = Math.atan2(tx, tz);
      let diff = goal - cur;
      while (diff > Math.PI) diff -= Math.PI * 2;
      while (diff < -Math.PI) diff += Math.PI * 2;
      const maxTurn = 22 * dt;
      const a = cur + clamp(diff, -maxTurn, maxTurn);
      f.fx = Math.sin(a); f.fz = Math.cos(a);
    }

    tryM1(f) {
      if (this.time < (f.m1LockUntil || 0)) return;
      if (this.time - f.lastM1 > 1.0) f.m1Chain = 0;
      f.m1Chain = (f.m1Chain % 4) + 1;
      f.lastM1 = this.time;
      f.action = { kind: 'm1', t: 0, n: f.m1Chain, data: {}, def: null };
      f.actionAt = this.time;
    }

    tryDash(f, dir) {
      const side = dir === 'left' || dir === 'right';
      const key = side ? 'side' : 'dash';
      if (!this.ready(f, key)) return;
      this.spend(f, key, side ? 2.0 : 4.5);
      let dx = f.fx, dz = f.fz;
      if (dir === 'back') { dx = -f.fx; dz = -f.fz; }
      else if (dir === 'right') { dx = -f.fz; dz = f.fx; }
      else if (dir === 'left') { dx = f.fz; dz = -f.fx; }
      const center = side ? this.nearestHostile(f, 12) : null;
      f.action = { kind: 'dash', t: 0, dir, dx, dz, data: { center, sign: 0, hit: false }, def: null };
      f.actionAt = this.time;
      if (side) f.iframes = Math.max(f.iframes, 0.12);
      if (center) {
        // orbit sign: which way around the target this side dash goes
        const rx = f.x - center.x, rz = f.z - center.z;
        f.action.data.sign = (rx * dz - rz * dx) > 0 ? -1 : 1;
      }
      this.fx('dash', f.x, 1, f.z, { dx, dz });
    }

    trySkill(f, slot) {
      let list = f.kit.skills;
      if (f.awakened > 0 && f.kit.awakened) list = f.kit.awakened;
      const def = list[slot - 1];
      if (!def) return;
      const key = def.key || def.id || def.name;
      if (!this.ready(f, key)) return;
      this.spend(f, key, def.cd);
      f.action = { kind: 'skill', t: 0, def, data: {}, fired: false };
      f.actionAt = this.time;
      if (def.start) def.start(this, f, f.action);
    }

    tryUlt(f) {
      if (f.ult < 100 || f.awakened > 0) return;
      if (f.kit.ult === 'awaken') {
        f.ult = 0;
        f.action = { kind: 'ult', t: 0, def: AWAKEN, data: {}, fired: false };
        f.actionAt = this.time;
        f.iframes = Math.max(f.iframes, 1.2);
        this.log('AI awakened: UNKILLABLE', 'ult');
      } else if (f.kit.ult) {
        f.ult = 0;
        f.action = { kind: 'ult', t: 0, def: f.kit.ult, data: {}, fired: false };
        if (f.kit.ult.start) f.kit.ult.start(this, f, f.action);
        this.log(`${f.name}: ${f.kit.ult.name}!`, 'ult');
      }
    }

    runAction(f, dt) {
      const a = f.action;
      a.t += dt;
      if (a.kind === 'm1') {
        const m = f.kit.m1;
        if (a.t < m.windup) { f.vx = f.fx * 6; f.vz = f.fz * 6; }
        else this.brake(f, dt);
        if (!a.fired && a.t >= m.windup) {
          a.fired = true;
          // TSB downslam: the 4th M1 thrown in the air slams the target down
          // (ragdoll) and goes through block; it ends the string
          if (!f.grounded && a.n >= 4) { a.slam = true; }
          const fin = a.n === 4;
          const hit = a.slam
            ? { dmg: m.fin, ragdoll: 1.0, kb: 8, up: -6, kind: 'melee', blockable: false, guard: 0, name: 'Downslam' }
            : fin
            ? { dmg: m.fin, ragdoll: 0.9, kb: 34, up: 9, kind: 'melee', guard: 34, name: 'M1' }
            : { dmg: m.dmg, stun: 0.5, kb: 3, kind: 'melee', guard: 10, name: 'M1' };
          this.arc(f, m.range, 0.45, hit, 'm1', 2);
        }
        if (a.t >= (a.n === 4 ? m.total + 0.15 : m.total)) {
          f.action = null;
          if (a.n === 4) f.m1LockUntil = this.time + 1.0;   // string cooldown after the 4th hit
        }
        return;
      }
      if (a.kind === 'dash') {
        const dur = 0.28;
        const sp = 70 * (1 - (a.t / dur) * 0.55);
        if (a.data.center && !a.data.center.dead) {
          const c = a.data.center;
          const rx = f.x - c.x, rz = f.z - c.z, r = hyp(rx, rz) || 1;
          let tx = -rz / r * a.data.sign, tz = rx / r * a.data.sign;
          const inward = (r - 6) / r;
          tx -= rx / r * inward * 0.6; tz -= rz / r * inward * 0.6;
          const tl = hyp(tx, tz) || 1;
          f.vx = tx / tl * sp; f.vz = tz / tl * sp;
          this.turnTo(f, c.x - f.x, c.z - f.z, dt * 3);
        } else {
          f.vx = a.dx * sp; f.vz = a.dz * sp;
        }
        if (a.dir === 'front' && !a.data.hit) {
          const e = this.firstInFront(f, 2.8, 0.5);
          if (e) {
            a.data.hit = true;
            const r = this.applyHit(f, e, { dmg: 2.5, stun: 0.65, kb: 2, hitsRagdoll: true, kind: 'melee', guard: 15, name: 'Dash' });
            if (r === 'hit') { e.ragdoll = 0; e.vx = f.fx * 6; e.vz = f.fz * 6; e.vy = Math.min(e.vy, 4); }
            f.vx *= 0.2; f.vz *= 0.2;
            f.action = null;
            return;
          }
        }
        if (a.t >= dur) { f.action = null; f.vx *= 0.3; f.vz *= 0.3; }
        return;
      }
      // skills / ult / counter follow-ups
      const d = a.def;
      if (d.aim && f.intent.lookX != null) this.turnTo(f, f.intent.lookX - f.x, f.intent.lookZ - f.z, dt);
      if (!d.tick || !a.data.charging) this.brake(f, dt);
      if (!a.fired && a.t >= d.windup) {
        a.fired = true;
        if (d.fire) d.fire(this, f, a);
      }
      if (d.tick) d.tick(this, f, a, dt);
      if (f.action === a && a.t >= d.dur) f.action = null;
    }

    physics(dt) {
      const alive = this.fighters;
      for (const f of alive) {
        if (f.lifted > 0) continue;
        const kitFloat = f.kit.float && f.ragdoll <= 0 && !f.dead;
        if (!f.grounded || f.vy > 0) f.vy -= GRAVITY * dt;
        f.x += f.vx * dt; f.z += f.vz * dt; f.y += f.vy * dt;
        const floor = kitFloat ? 0.8 : 0;
        if (f.y <= floor) {
          if (f.vy < -40 && f.ragdoll > 0) this.fx('dust', f.x, 0, f.z, {});
          f.y = floor; if (f.vy < 0) f.vy = 0; f.grounded = true;
        } else if (f.y > floor + 0.05) f.grounded = false;
        if ((f.ragdoll > 0 || f.dead) && f.grounded) { const k = Math.max(0, 1 - 3.2 * dt); f.vx *= k; f.vz *= k; }
        this.collide(f);
      }
      // soft separation
      for (let i = 0; i < alive.length; i++) {
        const a = alive[i];
        if (a.dead) continue;
        for (let j = i + 1; j < alive.length; j++) {
          const b = alive[j];
          if (b.dead) continue;
          const dx = b.x - a.x, dz = b.z - a.z, d = hyp(dx, dz), min = a.radius + b.radius;
          if (d < min && d > 1e-4 && Math.abs(a.y - b.y) < 4) {
            const push = (min - d) * 0.5;
            a.x -= dx / d * push; a.z -= dz / d * push;
            b.x += dx / d * push; b.z += dz / d * push;
          }
        }
      }
    }

    collide(f) {
      const r = f.radius;
      const speed = hyp(f.vx, f.vz);
      let slammed = false;
      for (const b of MAP.boxes) {
        if (f.y > b.h) continue;
        const cx = clamp(f.x, b.x - b.hw, b.x + b.hw), cz = clamp(f.z, b.z - b.hd, b.z + b.hd);
        let dx = f.x - cx, dz = f.z - cz;
        let d = hyp(dx, dz);
        if (d >= r) continue;
        if (d < 1e-6) {
          // centre inside the box: push out along the shallowest axis
          const px = b.hw - Math.abs(f.x - b.x), pz = b.hd - Math.abs(f.z - b.z);
          if (px < pz) { dx = Math.sign(f.x - b.x) || 1; dz = 0; d = 0; f.x = b.x + dx * (b.hw + r); }
          else { dz = Math.sign(f.z - b.z) || 1; dx = 0; d = 0; f.z = b.z + dz * (b.hd + r); }
        } else {
          f.x = cx + dx / d * r; f.z = cz + dz / d * r;
          dx /= d; dz /= d;
        }
        const vn = f.vx * dx + f.vz * dz;
        if (vn < 0) {
          if (f.ragdoll > 0 && speed > 26 && !f.dead) slammed = { nx: dx, nz: dz, b };
          f.vx -= vn * dx * 1.2; f.vz -= vn * dz * 1.2;
          if (f.ragdoll > 0) { f.vx *= 0.25; f.vz *= 0.25; }
        }
      }
      for (const c of MAP.circles) {
        if (f.y > c.h) continue;
        const dx = f.x - c.x, dz = f.z - c.z, d = hyp(dx, dz), min = r + c.r;
        if (d < min && d > 1e-6) {
          f.x = c.x + dx / d * min; f.z = c.z + dz / d * min;
          const nx = dx / d, nz = dz / d, vn = f.vx * nx + f.vz * nz;
          if (vn < 0) { f.vx -= vn * nx; f.vz -= vn * nz; }
        }
      }
      if (slammed) this.wallSlam(f, slammed);
    }

    wallSlam(f, s) {
      this.fx('wallslam', f.x - s.nx * f.radius, 3, f.z - s.nz * f.radius, { nx: s.nx, nz: s.nz });
      const att = f.lastHitBy;
      this.applyHit(att || f, f, { dmg: 3, ragdoll: 0.5, kb: 0, hitsRagdoll: true, blockable: false, counterable: false, kind: 'melee', name: 'Wall' });
      const ag = this.agent;
      if (att === ag && ag && !ag.dead && !ag.action && ag.ragdoll <= 0 && ag.stun <= 0 && this.ready(ag, 'wallcombo')
          && hyp(ag.x - f.x, ag.z - f.z) < 16 && !f.dead) {
        this.spend(ag, 'wallcombo', 6);
        ag.action = { kind: 'skill', t: 0, def: WALL_COMBO, data: { e: f, nx: s.nx, nz: s.nz }, fired: false };
        this.metrics.wallCombos++;
        this.log('AI wall combo: Sieve Manufacturer', 'combo');
      }
    }

    stepProjectiles(dt) {
      const keep = [];
      for (const p of this.projectiles) {
        p.age += dt;
        p.x += p.vx * dt; p.z += p.vz * dt;
        let dead = p.age >= p.life;
        if (!dead) {
          for (const b of MAP.boxes) {
            if (p.y < b.h && Math.abs(p.x - b.x) < b.hw && Math.abs(p.z - b.z) < b.hd) { dead = true; break; }
          }
        }
        if (!dead) {
          for (const c of MAP.circles) if (p.y < c.h && hyp(p.x - c.x, p.z - c.z) < c.r) { dead = true; break; }
        }
        if (!dead) {
          for (const e of this.fighters) {
            if (!this.canHit(p.owner, e) || e.dead) continue;
            if (hyp(e.x - p.x, e.z - p.z) < e.radius + p.r && Math.abs(e.y + 3 - p.y) < 4) {
              const r = this.applyHit(p.owner, e, Object.assign({ dirX: p.vx, dirZ: p.vz }, p.hit));
              if (r === 'evaded' || r === 'none') continue;
              if (p.owner === this.agent && (p.kind === 'bullet' || p.counted)) this.metrics.proj.h++;
              dead = true;
              break;
            }
          }
        }
        if (dead) this.fx('impact', p.x, p.y, p.z, { kind: p.kind });
        else keep.push(p);
      }
      this.projectiles = keep;
    }
  }

  // Ray (2D) vs AABB, returns distance or null
  function rayBox(x, z, dx, dz, b) {
    let tmin = 0, tmax = 1e9;
    const lo = [b.x - b.hw, b.z - b.hd], hi = [b.x + b.hw, b.z + b.hd], o = [x, z], d = [dx, dz];
    for (let i = 0; i < 2; i++) {
      if (Math.abs(d[i]) < 1e-9) { if (o[i] < lo[i] || o[i] > hi[i]) return null; }
      else {
        let t1 = (lo[i] - o[i]) / d[i], t2 = (hi[i] - o[i]) / d[i];
        if (t1 > t2) { const t = t1; t1 = t2; t2 = t; }
        tmin = Math.max(tmin, t1); tmax = Math.min(tmax, t2);
        if (tmin > tmax) return null;
      }
    }
    return tmin;
  }

  const AWAKEN = S({ name: 'Unkillable', windup: 0.6, dur: 1.2, cd: 0, range: 9, anim: 'awaken', attackKind: null,
    fire(sim, f) {
      f.awakened = 50;
      f.hp = Math.min(f.maxHp, f.hp + 20);
      sim.aoe(f, f.x, f.z, 9, { dmg: 5, ragdoll: 1.0, kb: 30, up: 10, blockable: false, hitsRagdoll: true, kind: 'melee', counterable: false, name: 'Unkillable' }, null);
      sim.fx('awaken', f.x, 0, f.z, { r: 9 });
    } });

  const COUNTER_FOLLOW = S({ name: 'Crossfire', windup: 0, dur: 1.25, cd: 0, anim: 'crossfire', attackKind: null,
    tick(sim, f, a) {
      const e = a.data.e;
      if (!e || e.dead) return;
      if (!a.data.tp) {
        a.data.tp = true;
        sim.fx('smoke', f.x, 2, f.z, {});
        f.x = e.x - e.fx * 3.2; f.z = e.z - e.fz * 3.2;
        sim.turnTo(f, e.x - f.x, e.z - f.z, 10);
        sim.fx('smoke', f.x, 2, f.z, {});
      }
      a.data.n = a.data.n || 0;
      while (a.data.n < 4 && a.t >= 0.15 + a.data.n * 0.15) {
        sim.applyHit(f, e, { dmg: 3, stun: 0.7, kb: 1, blockable: false, hitsRagdoll: true, kind: 'ranged', counterable: false, fx: 'gunshot', name: 'Crossfire' });
        sim.fx('muzzle', f.x + f.fx * 1.5, 3.2, f.z + f.fz * 1.5, {});
        a.data.n++;
      }
      if (!a.data.boom && a.t >= 0.85) {
        a.data.boom = true;
        sim.applyHit(f, e, { dmg: 9, ragdoll: 1.4, kb: 42, up: 12, blockable: false, hitsRagdoll: true, kind: 'ranged', counterable: false, fx: 'explosion', name: 'Crossfire' });
        sim.aoe(f, e.x, e.z, 6, { dmg: 6, ragdoll: 0.8, kb: 25, blockable: false, kind: 'ranged', counterable: false, name: 'Crossfire' }, null);
        sim.fx('explosion', e.x, 2, e.z, { r: 6 });
      }
    } });

  const PALM_COUNTER = S({ name: 'Flowing Counter', windup: 0, dur: 0.7, cd: 0, anim: 'shove', attackKind: null,
    tick(sim, f, a) {
      if (a.data.done || a.t < 0.15) return;
      a.data.done = true;
      const e = a.data.e;
      if (e && !e.dead) sim.applyHit(f, e, { dmg: 12, ragdoll: 1.0, kb: 45, up: 8, blockable: false, hitsRagdoll: true, kind: 'melee', counterable: false, name: 'Flowing Counter' });
    } });

  const WALL_COMBO = S({ name: 'Sieve Manufacturer', windup: 0, dur: 1.2, cd: 0, anim: 'pistols', attackKind: null,
    tick(sim, f, a) {
      const e = a.data.e;
      if (!e || e.dead) { f.action = null; return; }
      if (!a.data.pinned) {
        a.data.pinned = true;
        f.x = e.x + a.data.nx * 3.2; f.z = e.z + a.data.nz * 3.2;
        sim.turnTo(f, e.x - f.x, e.z - f.z, 10);
      }
      a.data.n = a.data.n || 0;
      while (a.data.n < 4 && a.t >= 0.12 + a.data.n * 0.25) {
        const last = a.data.n === 3;
        e.vx = e.vz = 0;
        sim.applyHit(f, e, last
          ? { dmg: 3, ragdoll: 1.1, kb: 26, up: 8, blockable: false, hitsRagdoll: true, kind: 'ranged', counterable: false, fx: 'gunshot', dirX: -a.data.nx, dirZ: -a.data.nz, name: 'Wall Combo' }
          : { dmg: 3, stun: 0.6, kb: 0, blockable: false, hitsRagdoll: true, kind: 'ranged', counterable: false, fx: 'gunshot', name: 'Wall Combo' });
        if (!last) { e.ragdoll = 0; }
        sim.fx('muzzle', f.x + f.fx * 1.5, 3.2, f.z + f.fz * 1.5, {});
        a.data.n++;
      }
    } });

  /* ------------------------------------------------------------ DIRECTOR */
  class Director {
    constructor(sim) {
      this.sim = sim;
      this.wave = -1;
      this.state = 'start';
      this.timer = 1.5;
      this.tokens = new Set();
      this.rangedToken = null;
      this.tokenT = 0;
      this.rangedT = 0;
      this.spawnQueue = [];
      this.totalBots = sim.opts.waves.reduce((n, w) => n + w.bots.length, 0);
      this.killed = 0;
    }
    get living() { return this.sim.fighters.filter(f => f.team === 'bots' && !f.dead); }
    update(dt) {
      const sim = this.sim;
      if (sim.result) return;
      if (sim.opts.mode === 'duel') { this.updateDuel(); return; }
      const ag = sim.agent;
      if (ag && ag.dead) { sim.result = 'lose'; sim.log('The AI fell. Bots win.', 'death'); return; }
      if (this.state === 'start' || this.state === 'intermission') {
        this.timer -= dt;
        if (this.timer <= 0) this.startWave();
        return;
      }
      // spawn trickle
      if (this.spawnQueue.length) {
        this.spawnT = (this.spawnT || 0) - dt;
        if (this.spawnT <= 0) { this.spawnOne(this.spawnQueue.shift()); this.spawnT = 0.35; }
      }
      if (this.state === 'fighting' && !this.spawnQueue.length && this.living.length === 0) {
        if (this.wave >= sim.opts.waves.length - 1 || sim.opts.mode === 'chaos') {
          this.state = 'done'; sim.result = 'win';
          sim.log('ALL BOTS DEFEATED. The AI wins.', 'win');
        } else {
          this.state = 'intermission'; this.timer = sim.opts.interWave;
          if (ag) { ag.hp = Math.min(ag.maxHp, ag.hp + sim.opts.heal); }
          sim.log(`${sim.opts.waves[this.wave].name} cleared`, 'win');
        }
      }
      this.updateTokens(dt);
    }
    startWave() {
      const sim = this.sim;
      this.state = 'fighting';
      if (sim.opts.mode === 'chaos') {
        this.wave = sim.opts.waves.length - 1;
        this.spawnQueue = sim.opts.waves.flatMap(w => w.bots);
        this.tokenCount = 4;
        sim.log('CHAOS: every bot at once', 'wave');
      } else {
        this.wave++;
        const w = sim.opts.waves[this.wave];
        this.spawnQueue = w.bots.slice();
        this.tokenCount = w.tokens;
        sim.log(`${w.name}: ${w.bots.length} bots`, 'wave');
      }
      this.spawnT = 0;
      this.spawnIdx = Math.floor(sim.rng() * MAP.spawns.length);
    }
    spawnOne(kitId) {
      const sim = this.sim;
      const [x, z] = MAP.spawns[this.spawnIdx++ % MAP.spawns.length];
      const f = sim.add(kitId, 'bots', x + (sim.rng() - 0.5) * 6, z + (sim.rng() - 0.5) * 6, new BotController());
      f.y = 18; f.vy = -10; f.grounded = false;
      f.spawnShield = 1.4;
      f.hp = f.maxHp = Math.round(f.kit.hp * sim.opts.botScale);
      sim.fx('spawn', f.x, 0, f.z, { team: 'bots' });
      return f;
    }
    updateTokens(dt) {
      const sim = this.sim;
      this.tokenT -= dt; this.rangedT -= dt;
      const bots = this.living;
      if (this.tokenT <= 0) {
        this.tokenT = 1.2;
        const ag = sim.agent;
        if (!ag) return;
        const sorted = bots.slice().sort((a, b) => hyp(a.x - ag.x, a.z - ag.z) - hyp(b.x - ag.x, b.z - ag.z));
        const next = new Set();
        // champions always get a token
        for (const b of sorted) if (b.kitId === 'champion') next.add(b);
        for (const b of sorted) { if (next.size >= (this.tokenCount || 2)) break; next.add(b); }
        this.tokens = next;
      }
      if (this.rangedT <= 0 || (this.rangedToken && this.rangedToken.dead)) {
        const w = sim.opts.waves[Math.max(0, this.wave)] || {};
        this.rangedT = w.rangedEvery || 2.6;
        const pool = bots.filter(b => !this.tokens.has(b));
        this.rangedToken = pool.length ? pool[Math.floor(sim.rng() * pool.length)] : null;
      }
    }
    hasToken(f) { return this.sim.opts.mode === 'duel' || this.tokens.has(f); }
    hasRanged(f) { return this.rangedToken === f; }
    updateDuel() {
      const sim = this.sim;
      if (this.state === 'start') { this.state = 'fighting'; sim.log('DUEL: you vs the AI', 'wave'); }
      const ag = sim.agent;
      const pl = sim.fighters.find(f => f.team === 'player');
      if (ag && ag.dead) { sim.result = 'lose'; sim.log('You beat the AI!', 'win'); }
      else if (pl && pl.dead) { sim.result = 'win'; sim.log('The AI beat you.', 'death'); }
    }
  }

  /* -------------------------------------------------------- BOT CONTROLLER */
  class BotController {
    attach(sim, f) {
      const prof = sim.opts.botProfile;
      this.p = Object.assign({}, BOT_PROFILE[f.kitId] || BOT_PROFILE.default,
        typeof prof === 'string' ? BOT_PROFILE[prof] || {} : prof || {});
      this.next = 0;
      this.blockUntil = 0;
      this.orbit = sim.rng() < 0.5 ? -1 : 1;
      this.orbitFlip = 0;
    }
    think(sim, f) {
      const it = f.intent;
      const tgt = this.target(sim, f);
      if (!tgt) { it.mx = it.mz = 0; it.block = false; return; }
      const dx = tgt.x - f.x, dz = tgt.z - f.z, d = hyp(dx, dz) || 1, ux = dx / d, uz = dz / d;
      it.lookX = tgt.x; it.lookZ = tgt.z; it.face = true;
      if (sim.time < this.blockUntil) { it.block = true; it.mx = it.mz = 0; return; }
      it.block = false;
      if (sim.time < this.next) return;
      this.next = sim.time + this.p.think * (0.7 + sim.rng() * 0.6);
      const r = sim.rng;

      if (f.ragdoll > 0) {
        if (d < 16 && f.ragdoll > 0.15 && sim.ready(f, 'evasive') && r() < this.p.evasive) it.evasive = true;
        return;
      }
      // defense against the target's attacks
      let th = sim.threatOf(tgt);
      if (th) { if (this.seenAct !== tgt.action) { this.seenAct = tgt.action; this.seenAt = sim.time; } if (sim.time - this.seenAt < this.p.react) th = null; }
      const facingMe = -(tgt.fx * ux + tgt.fz * uz) > 0.35;
      if (th && facingMe && d < th.range + 2 && !f.action) {
        const cs = f.kit.counterSlot;
        const cdef = cs && f.kit.skills[cs - 1];
        if (th.kind === 'melee' && cdef && sim.ready(f, cdef.key || cdef.id || cdef.name) && r() < this.p.counter) { it.skill = cs; return; }
        if ((th.kind === 'beam' || th.kind === 'ranged') && sim.ready(f, 'side') && r() < this.p.dodge + 0.2) { it.dash = r() < 0.5 ? 'left' : 'right'; return; }
        if (r() < this.p.block) { this.blockUntil = sim.time + 0.3 + r() * 0.4; it.block = true; it.mx = it.mz = 0; return; }
        if (r() < this.p.dodge && sim.ready(f, 'side')) { it.dash = r() < 0.5 ? 'left' : 'right'; return; }
      }
      // ultimate
      if (f.ult >= 100 && f.kit.ult && f.kit.ult !== 'awaken' && d <= f.kit.ult.range * 0.9 && r() < 0.5) { it.ult = true; return; }

      const token = sim.director.hasToken(f);
      if (!token) {
        if (sim.time > this.orbitFlip) { this.orbitFlip = sim.time + 2 + r() * 3; if (r() < 0.4) this.orbit *= -1; }
        const want = 13 + (f.id % 3) * 3;
        const radial = clamp((d - want) / 4, -1, 1);
        let mx = ux * radial - uz * this.orbit * 0.8, mz = uz * radial + ux * this.orbit * 0.8;
        const ml = hyp(mx, mz) || 1;
        it.mx = mx / ml; it.mz = mz / ml; it.sprint = d > 30;
        if (sim.director.hasRanged(f)) {
          const slot = this.pickSkill(sim, f, d, true);
          if (slot && r() < 0.35) it.skill = slot;
        }
        return;
      }
      if (d > f.kit.m1.range - 0.5) {
        it.mx = ux; it.mz = uz; it.sprint = d > 18;
        const slot = this.pickSkill(sim, f, d, false);
        if (slot && r() < this.p.skill) { it.skill = slot; return; }
        if (d > 9 && d < 20 && sim.ready(f, 'dash') && r() < (this.p.rush != null ? this.p.rush : 0.25)) { it.dash = 'front'; return; }
      } else {
        it.mx = -uz * this.orbit * 0.25; it.mz = ux * this.orbit * 0.25;
        const slot = this.pickSkill(sim, f, d, false);
        if (slot && r() < this.p.skill * 0.35) { it.skill = slot; return; }
        it.m1 = true;
      }
    }
    target(sim, f) {
      // every bot is tasked with killing the AI; in duel the player fights it instead
      if (sim.agent && !sim.agent.dead && sim.hostile(f, sim.agent)) return sim.agent;
      return sim.nearestHostile(f, 300);
    }
    pickSkill(sim, f, d, rangedOnly) {
      const list = f.kit.skills;
      const start = Math.floor(sim.rng() * list.length);
      for (let i = 0; i < list.length; i++) {
        const idx = (start + i) % list.length;
        const s = list[idx];
        if (s.token === 'counter') continue;
        if (rangedOnly && s.attackKind !== 'ranged') continue;
        if (!sim.ready(f, s.key || s.id || s.name)) continue;
        if (s.token === 'buff') { if (d < 12) return idx + 1; continue; }
        if (d <= s.range && d >= (s.attackKind === 'ranged' ? 6 : 0)) return idx + 1;
      }
      return 0;
    }
  }

  /* --------------------------------------------- AGENT CONTROLLER (Lua) */
  // Drives a fighter with the Lua brain. Simulates network latency: the brain
  // sees the world RTT/2 late and its inputs land RTT/2 later.
  class AgentController {
    constructor(host, cfg) {
      this.host = host;
      this.cfg = cfg || {};
      this.hz = this.cfg.hz || 30;
      this.queue = [];
      this.buf = [];
      this.next = 0;
      this.last = null;
      this.keys = {};
    }
    attach(sim, f) {
      this.id = f.id;
      const cfg = Object.assign({ seed: sim.opts.seed }, this.cfg.brain || {});
      this.host.newBrain(f.id, cfg);
    }
    think(sim, f) {
      const half = sim.latency / 2;
      if (half > 0) {
        this.buf.push(sim.snapshotFor(f));
        while (this.buf.length > 2 && this.buf[1].t <= sim.time - half) this.buf.shift();
      }
      if (sim.time >= this.next) {
        this.next = sim.time + 1 / this.hz;
        let snap;
        if (half > 0) {
          snap = this.buf[0];
          snap = Object.assign({}, snap, { t: sim.time, ping: sim.latency });
        } else snap = sim.snapshotFor(f);
        const it = this.host.update(this.id, snap, 1 / this.hz);
        this.last = it;
        this.queue.push({ at: sim.time + half, it });
      }
      while (this.queue.length && this.queue[0].at <= sim.time + 1e-9) this.apply(sim, f, this.queue.shift().it);
    }
    apply(sim, f, it) {
      const t = f.intent;
      t.mx = it.move ? it.move.x : 0; t.mz = it.move ? it.move.z : 0;
      t.sprint = !!it.sprint; t.block = !!it.block;
      t.face = !!it.face;
      if (it.lookAt) { t.lookX = it.lookAt.x; t.lookZ = it.lookAt.z; } else { t.lookX = t.lookZ = null; }
      if (it.m1) t.m1 = true;
      if (it.dash) t.dash = it.dash;
      if (it.skill) t.skill = it.skill;
      if (it.ult) t.ult = true;
      if (it.evasive) t.evasive = true;
      if (it.jump) t.jump = true;
      // key overlay for the HUD
      const now = sim.time;
      const k = this.keys;
      const mark = (name) => { k[name] = now; };
      if (it.m1) mark('M1');
      if (it.dash || it.evasive) mark('Q');
      if (it.skill) mark(String(it.skill));
      if (it.ult) mark('G');
      if (it.jump) mark('Space');
      if (it.block) mark('F');
      if (it.dash === 'left') mark('A');
      if (it.dash === 'right') mark('D');
      if (it.dash === 'back') mark('S');
      if (it.dash === 'front') mark('W');
      if (it.move && (Math.abs(it.move.x) + Math.abs(it.move.z)) > 0.2 && it.lookAt) {
        const fx = it.lookAt.x - f.x, fz = it.lookAt.z - f.z, fl = hyp(fx, fz) || 1;
        const lx = fx / fl, lz = fz / fl;
        const fwd = it.move.x * lx + it.move.z * lz, right = -lz * it.move.x + lx * it.move.z;
        if (fwd > 0.35) mark('W'); if (fwd < -0.35) mark('S');
        if (right > 0.35) mark('D'); if (right < -0.35) mark('A');
      }
    }
  }

  /* ----------------------------------------------------------- factory */
  function createMatch(opts, host) {
    opts = Object.assign({}, DIFFICULTY[opts.difficulty || 'normal'] || {}, opts);
    const sim = new Sim(opts);
    const agentCtl = new AgentController(host, opts.agent || {});
    sim.agent = sim.add('hero', 'hero', MAP.start[0], MAP.start[1], agentCtl);
    sim.agent.fz = -1;
    sim.agentCtl = agentCtl;
    return sim;
  }

  return { DT, MAP, KITS, WAVES, DIFFICULTY, BOT_SKILLS, Sim, Fighter, BotController, AgentController, Director, createMatch, makeRng, emptyIntent, hyp };
});
