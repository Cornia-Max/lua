#!/usr/bin/env bash
# Runs the Lua tests on the real Luau VM (the VM Roblox uses).
#   1. compiles UndyingHeroAI.lua with luau-compile (syntax check)
#   2. brain spec: BRAIN section + tests/brain_spec.luau
#   3. runtime smoke test: mocked Roblox + full script + tests/roblox_mock_steps.luau
#   4. the same mock with a phone / no WindUI, real-game fight scenarios, runtime bug cases
#      (tests/roblox_mock_steps_runtime.luau), and a start-up that fails half way
set -euo pipefail
cd "$(dirname "$0")/.."
command -v luau >/dev/null || { echo "luau not found: https://github.com/luau-lang/luau/releases"; exit 1; }
mkdir -p build

echo "== luau-compile (syntax) =="
luau-compile --binary UndyingHeroAI.lua > /dev/null && echo "ok"
# also unoptimised: that is where Lua's limit of 200 local variables per function shows up
# (an executor that compiles this way would refuse to load the script)
luau-compile -O0 --binary UndyingHeroAI.lua > /dev/null && echo "ok (unoptimised: under the 200-locals limit)"

echo "== brain spec =="
{
  echo 'local Brain = (function()'
  sed -n '/^--@@BRAIN_BEGIN/,/^--@@BRAIN_END/p' UndyingHeroAI.lua
  echo 'end)()'
  cat tests/brain_spec.luau
} > build/brain_spec_combined.luau
luau build/brain_spec_combined.luau

if [ -f tests/roblox_mock.luau ]; then
  # start-up lines ("[UndyingHeroAI] ...") are hidden; failures still print
  quiet() { grep -v '^\[UndyingHeroAI\] ' || true; }

  echo "== roblox runtime smoke test (mocked services) =="
  cat tests/roblox_mock.luau UndyingHeroAI.lua tests/roblox_mock_steps.luau > build/roblox_mock_combined.luau
  luau build/roblox_mock_combined.luau | quiet; test "${PIPESTATUS[0]}" -eq 0

  echo "== fallback: WindUI download fails, phone, controls can't be paused =="
  { echo 'MockWindUIFail = true; MockTouch = true; MockRequireFails = true; MockControlsFight = true'
    cat tests/roblox_mock.luau UndyingHeroAI.lua tests/roblox_mock_steps_fallback.luau; } > build/roblox_mock_fallback.luau
  luau build/roblox_mock_fallback.luau | quiet; test "${PIPESTATUS[0]}" -eq 0

  echo "== real-game fights: unknown animations, hit reactions, a blocker, effects =="
  for sc in still spam nonstop strafe watcher blocker effects known messages; do
    { echo "MockScenario = '$sc'; MockTSB = true"
      cat tests/roblox_mock.luau UndyingHeroAI.lua tests/roblox_mock_steps_fight.luau; } > build/roblox_mock_fight.luau
    luau build/roblox_mock_fight.luau | quiet; test "${PIPESTATUS[0]}" -eq 0
  done

  echo "== runtime bugs: one case each, from a freshly loaded script =="
  for c in lock perf stun watchdog lag ult rate jump badmodel menu training sees close blast weights backup; do
    { echo "MockCase = '$c'"
      cat tests/roblox_mock.luau UndyingHeroAI.lua tests/roblox_mock_steps_runtime.luau; } > build/roblox_mock_runtime.luau
    luau build/roblox_mock_runtime.luau | quiet; test "${PIPESTATUS[0]}" -eq 0
  done

  echo "== fatal: start-up fails half way =="
  { echo 'MockFailHeartbeat = true'
    cat tests/roblox_mock.luau UndyingHeroAI.lua tests/roblox_mock_steps_fatal.luau; } > build/roblox_mock_fatal.luau
  luau build/roblox_mock_fatal.luau | quiet; test "${PIPESTATUS[0]}" -eq 0
fi
