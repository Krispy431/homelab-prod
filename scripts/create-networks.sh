#!/usr/bin/env bash
# One-time setup: create the Docker networks that several stacks share.
#
# They are "external" networks: created once, here, instead of by a compose
# file. That way no single stack owns them, and taking one stack down never
# removes a network the others still use. Safe to run again; existing
# networks are left alone.
#
#   proxy    : Traefik + every app with a web UI. Normal bridge (has internet).
#   database : Postgres + the apps that use it. --internal = no internet access.
#   socket   : socket-proxy + Traefik + Homepage. --internal.
set -euo pipefail

create() {
  local name="$1"; shift
  if docker network inspect "$name" >/dev/null 2>&1; then
    echo "exists:  $name"
  else
    docker network create "$@" "$name" >/dev/null
    echo "created: $name"
  fi
}

create proxy
create database --internal
create socket --internal
