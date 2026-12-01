#!/bin/bash

podman run \
  --privileged \
  --rm \
  -it \
  -v ~/.claude-devc:/home/dev/.claude \
  -v ~/.claude-devc.json:/home/dev/.claude.json \
  -v ~/.codex-devc:/home/dev/.codex \
  -v ./:/working \
  -w /working \
  devc:latest

