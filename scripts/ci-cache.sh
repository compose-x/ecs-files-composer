#!/bin/sh
# Minimal GitHub-Actions-compatible cache client for NODELESS runners.
#
# Why this exists: this repo's CI deliberately runs plain-shell steps in
# stock python containers (no node), and the runner network cannot reach
# github.com — so `actions/cache@v4` (a Node action fetched from GitHub)
# is unavailable. The act-runner cache SERVER is still fully functional;
# this script speaks its REST protocol directly:
#
#   GET  /_apis/artifactcache/cache?keys=K1,K2&version=V   -> entry|204
#   POST /_apis/artifactcache/caches {key,version,size}    -> {cacheId}
#   PATCH /_apis/artifactcache/caches/{id} Content-Range   -> upload body
#   POST /_apis/artifactcache/caches/{id}                  -> commit
#   GET  {archiveLocation} (signed, no auth)               -> tarball
#
# Best-effort by design: every failure path exits 0 with a message — the
# cache must never break CI.
set -u

MODE="${1:-}"; KEY="${2:-}"; LOCKFILE="${3:-}"; shift 3 2>/dev/null; PATHS="$@"
BASE="${ACTIONS_CACHE_URL:-}"  # unset on runner 13 external mode; fallback below
[ -n "$BASE" ] || BASE="http://192.168.214.43:8088"   # shared act-cache VIP
BASE="${BASE%/}"
TOK="${ACTIONS_RUNTIME_TOKEN:-}"
V="ecs-files-composer-v1"

die0() { echo "ci-cache: $* (ignored)"; exit 0; }

[ -n "$BASE" ] || die0 "ACTIONS_CACHE_URL not set (no cache server)"
[ -n "$TOK" ] || die0 "ACTIONS_RUNTIME_TOKEN not set"
[ -n "$KEY" ] && [ -n "$LOCKFILE" ] && [ -n "$PATHS" ] || die0 "usage: ci-cache.sh restore|save KEY LOCKFILE PATHS..."
command -v curl >/dev/null 2>&1 || die0 "curl not available in container"
command -v tar >/dev/null 2>&1 || die0 "tar not available in container"

HASH=$(sha256sum "$LOCKFILE" 2>/dev/null | cut -c1-16) || die0 "cannot hash $LOCKFILE"
EXACT="${KEY}-${HASH}"
PREFIX="${KEY}-"

# all paths absolute; tar drops leading '/', we extract at /
ABS=""
for p in $PATHS; do
  case "$p" in /*) AP="$p" ;; *) AP="$(pwd)/$p" ;; esac
  [ -e "$AP" ] && ABS="$ABS $AP"
done

json_field() { sed -n "s/.*\"$1\":\"\{0,1\}\([^\",}]*\).*/\1/p" | head -1; }

case "$MODE" in
restore)
  CODE=$(curl -s -o /tmp/ci-cache-lookup.json -w '%{http_code}' \
    -H "Authorization: Bearer $TOK" \
    "$BASE/_apis/artifactcache/cache?keys=${EXACT},${PREFIX}&version=${V}") \
    || die0 "lookup request failed"
  [ "$CODE" = "200" ] || die0 "lookup miss (http $CODE)"
  LOC=$(json_field archiveLocation < /tmp/ci-cache-lookup.json)
  HIT=$(json_field cacheKey < /tmp/ci-cache-lookup.json)
  [ -n "$LOC" ] || die0 "no archiveLocation in response"
  echo "ci-cache: restoring from '$HIT'"
  curl -sf "$LOC" | tar -xzf - -C / || die0 "download/extract failed"
  echo "ci-cache: restored"
  ;;
save)
  [ -n "$ABS" ] || die0 "nothing cacheable exists yet (first run keeps going)"
  CODE=$(curl -s -o /dev/null -w '%{http_code}' \
    -H "Authorization: Bearer $TOK" \
    "$BASE/_apis/artifactcache/cache?keys=${EXACT}&version=${V}")
  [ "$CODE" = "200" ] && die0 "exact key already cached"
  TB=$(mktemp /tmp/ci-cache-XXXXXX.tar.gz)
  tar -czf "$TB" $ABS || { rm -f "$TB"; die0 "tar failed"; }
  SIZE=$(wc -c < "$TB" | tr -d ' ')
  [ "$SIZE" -gt 0 ] || { rm -f "$TB"; die0 "empty tarball"; }
  ID=$(curl -sf -X POST \
    -H "Authorization: Bearer $TOK" -H 'Content-Type: application/json' \
    -d "{\"key\":\"$EXACT\",\"version\":\"$V\",\"size\":$SIZE}" \
    "$BASE/_apis/artifactcache/caches" | json_field cacheId) \
    || { rm -f "$TB"; die0 "reserve failed"; }
  [ -n "$ID" ] || { rm -f "$TB"; die0 "no cacheId"; }
  curl -sf -X PATCH \
    -H "Authorization: Bearer $TOK" \
    -H "Content-Range: bytes 0-$((SIZE-1))/$SIZE" \
    -H 'Content-Type: application/octet-stream' \
    --data-binary "@$TB" \
    "$BASE/_apis/artifactcache/caches/$ID" || { rm -f "$TB"; die0 "upload failed"; }
  curl -sf -X POST \
    -H "Authorization: Bearer $TOK" -H 'Content-Type: application/json' \
    -d "{\"key\":\"$EXACT\",\"version\":\"$V\",\"size\":$SIZE}" \
    "$BASE/_apis/artifactcache/caches/$ID" > /dev/null || { rm -f "$TB"; die0 "commit failed"; }
  rm -f "$TB"
  echo "ci-cache: saved $EXACT ($SIZE bytes)"
  ;;
*)
  echo "ci-cache: unknown mode '$MODE' (ignored)"
  ;;
esac
exit 0
