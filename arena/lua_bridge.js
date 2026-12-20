/*
  Lua bridge: runs the BRAIN section of UndyingHeroAI.lua inside Fengari
  (a Lua 5.3 VM written in JavaScript). The arena hands the brain plain
  snapshot tables and reads its intent back, exactly like the Roblox runtime.
*/
(function (root, factory) {
  if (typeof module === 'object' && module.exports) module.exports = factory(require('fengari'));
  else root.LuaBridge = factory(root.fengari);
})(typeof self !== 'undefined' ? self : this, function (fengari) {
  'use strict';
  const { lua, lauxlib, lualib, to_luastring } = fengari;

  // Pulls the brain out of the single-file script, between the @@BRAIN markers.
  function extractBrain(fullSource) {
    const a = fullSource.indexOf('--@@BRAIN_BEGIN');
    const b = fullSource.indexOf('--@@BRAIN_END');
    if (a < 0 || b < 0) throw new Error('BRAIN markers not found in UndyingHeroAI.lua');
    return fullSource.slice(a, b);
  }

  const GLUE = `
    __inst = {}
    function __new(id, cfg) __inst[id] = Brain.new(cfg) end
    function __update(id, snap, dt) return __inst[id]:update(snap, dt) end
    function __configure(id, t) __inst[id]:configure(t) end
    function __forget(id) __inst[id]:forget() end
    function __report(id)
      local b = __inst[id]
      local t = b:telemetry()
      local enemy = nil
      if b.targetId ~= nil then enemy = b:enemyReport(b.targetId) end
      return { stats = t.stats, tactics = t.tactics, state = b.state, reason = b.reason, enemy = enemy, version = Brain.VERSION }
    end
  `;

  class LuaBrainHost {
    constructor(brainSource) {
      const L = (this.L = lauxlib.luaL_newstate());
      lualib.luaL_openlibs(L);
      this.keyCache = new Map();
      this.run(brainSource, '=UndyingHeroAI.lua#BRAIN', 1);
      lua.lua_setglobal(L, to_luastring('Brain'));
      this.run(GLUE, '=glue', 0);
      this.calls = 0;
      this.time = 0;
    }

    run(src, name, nres) {
      const L = this.L;
      if (lauxlib.luaL_loadbuffer(L, to_luastring(src), null, to_luastring(name)) !== lua.LUA_OK) {
        throw new Error('Lua load error: ' + lua.lua_tojsstring(L, -1));
      }
      if (lua.lua_pcall(L, 0, nres, 0) !== lua.LUA_OK) {
        throw new Error('Lua run error: ' + lua.lua_tojsstring(L, -1));
      }
    }

    key(k) {
      let s = this.keyCache.get(k);
      if (!s) { s = to_luastring(k); this.keyCache.set(k, s); }
      return s;
    }

    push(v) {
      const L = this.L;
      if (v === null || v === undefined) lua.lua_pushnil(L);
      else if (typeof v === 'number') lua.lua_pushnumber(L, v);
      else if (typeof v === 'boolean') lua.lua_pushboolean(L, v);
      else if (typeof v === 'string') lua.lua_pushstring(L, this.key(v));
      else if (Array.isArray(v)) {
        lua.lua_createtable(L, v.length, 0);
        for (let i = 0; i < v.length; i++) { this.push(v[i]); lua.lua_rawseti(L, -2, i + 1); }
      } else {
        lua.lua_createtable(L, 0, 8);
        for (const k in v) {
          const x = v[k];
          if (x === undefined || x === null) continue;
          this.push(x);
          lua.lua_setfield(L, -2, this.key(k));
        }
      }
    }

    read(idx, depth) {
      const L = this.L;
      depth = depth || 0;
      switch (lua.lua_type(L, idx)) {
        case lua.LUA_TNIL: return null;
        case lua.LUA_TBOOLEAN: return lua.lua_toboolean(L, idx);
        case lua.LUA_TNUMBER: return lua.lua_tonumber(L, idx);
        case lua.LUA_TSTRING: return lua.lua_tojsstring(L, idx);
        case lua.LUA_TTABLE: {
          if (depth > 6) return null;
          idx = lua.lua_absindex(L, idx);
          const out = {};
          let arr = true, n = 0;
          lua.lua_pushnil(L);
          while (lua.lua_next(L, idx) !== 0) {
            let key;
            if (lua.lua_type(L, -2) === lua.LUA_TNUMBER) { key = lua.lua_tonumber(L, -2); n++; }
            else { key = lua.lua_tojsstring(L, -2); arr = false; }
            out[key] = this.read(-1, depth + 1);
            lua.lua_pop(L, 1);
          }
          if (arr && n > 0) { const a = []; for (let i = 1; i <= n; i++) a.push(out[i]); return a; }
          return out;
        }
        default: return null;
      }
    }

    call(fname, args, nres) {
      const L = this.L;
      lua.lua_getglobal(L, this.key(fname));
      for (const a of args) this.push(a);
      if (lua.lua_pcall(L, args.length, nres, 0) !== lua.LUA_OK) {
        const msg = lua.lua_tojsstring(L, -1);
        lua.lua_pop(L, 1);
        throw new Error('brain error in ' + fname + ': ' + msg);
      }
      let res = null;
      if (nres > 0) { res = this.read(-1); lua.lua_pop(L, nres); }
      return res;
    }

    newBrain(id, cfg) { this.call('__new', [id, cfg || {}], 0); }
    update(id, snap, dt) {
      const t0 = (typeof performance !== 'undefined' ? performance : Date).now();
      const r = this.call('__update', [id, snap, dt], 1);
      this.time += (typeof performance !== 'undefined' ? performance : Date).now() - t0;
      this.calls++;
      return r;
    }
    configure(id, t) { this.call('__configure', [id, t], 0); }
    forget(id) { this.call('__forget', [id], 0); }
    report(id) { return this.call('__report', [id], 1); }
  }

  return { LuaBrainHost, extractBrain };
});
