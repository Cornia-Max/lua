#!/usr/bin/env bash
# bladeball/run.sh [fights per shard]   the arena, split over the machine's cores
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
cat tests/roblox_mock.luau bladeball/roblox_pre.luau BladeBallAI.lua bladeball/roblox_test.luau > build/bb_mock.luau
luau build/bb_mock.luau | tail -8
N="${1:-60}"; J="$(nproc)"; mkdir -p build/bb${TAG:-}
rm -f build/bb${TAG:-}/*.out
job() { # who mode seed n
  local f="build/bb${TAG:-}/$1.$2.$3"
  { echo "local Core = (function()"; sed '/^--@@CORE_END/q' ${SRC:-BladeBallAI.lua}; echo "return Core end)()"
    echo "ARENA_WHO='$1' ARENA_MODE='$2' ARENA_SEED=$3 ARENA_N=$4 ${ARENA_EXTRA:-}"; cat bladeball/arena.luau; } > "$f.luau"
  luau -O2 "$f.luau" > "$f.out"
}
export -f job; export SRC="${SRC:-BladeBallAI.lua}" TAG="${TAG:-}" ARENA_EXTRA="${ARENA_EXTRA:-}"
{ for who in ${WHO:-ai base}; do for m in ${MODES:-shots close climb rally round}; do for s in ${SEEDS:-1 2 3 4}; do echo "$who $m $s $N"; done; done; done; } | xargs -P "$J" -L 1 bash -c 'job "$@"' _
for who in ${WHO:-ai base}; do
  echo "== $who"
  grep -h '^#' build/bb${TAG:-}/$who.*.out | head -${TRACE:-0} || true
  cat build/bb${TAG:-}/$who.*.out | awk '$1=="why"{k=$2; n=$3; $1=$2=$3=""; W[k": "$0]+=n; next} /^#/{next}
    $1=="shots"{o[$2]+=$3;f[$2]+=$4;w[$2]+=$5} $1=="climb"{lw+=$3;ln+=$4;lb+=$5;lt+=$6;lk++} $1=="close"{cw[$2]+=$3;cn[$2]+=$4;cb[$2]+=$5;cc[$2]+=$6} $1=="rally"{rw+=$3;rn+=$4;rb+=$5;rt+=$6} $1=="round"{qw+=$3;qn+=$4;qb+=$5}
    END{for(k in W) printf "  missed, %s: %d\n",k,W[k]; for(i=1;i<=5;i++){s=(i==1?100:i==2?200:i==3?400:i==4?700:1000); if(f[s]) printf "  %4d studs/s: blocked %d of %d (%.1f%%), wasted presses %d\n",s,o[s],f[s],100*o[s]/f[s],w[s]}
    m=split("300 600 900 1300 2000",Q," "); for(i=1;i<=m;i++){s=Q[i]; if(cn[s]) printf "  point blank %4d studs/s: 40 in a row %d of %d (%.0f%%), each ball blocked %.1f%%, lost to a trip shorter than a frame %d\n",s,cw[s],cn[s],100*cw[s]/cn[s],100*cb[s]/(cb[s]+cn[s]-cw[s]),cc[s]}
    if(ln) printf "  up close, ball speeding up to 2000: 100 blocks in a row %d of %d (%.0f%%), %.1f blocks on average, half get past %d studs/s\n",lw,ln,100*lw/ln,lb/ln,lt/lk
    if(rn) printf "  rally to 900 studs/s, 60 blocks in a row: %d of %d (%.0f%%), %.1f blocks on average, top speed %d\n",rw,rn,100*rw/rn,rb/rn,rt/rn
    if(qn) printf "  eight-player round won: %d of %d (%.0f%%), %.1f blocks each\n",qw,qn,100*qw/qn,qb/qn}'
done
