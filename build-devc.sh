#!/bin/bash

DATE="$(date '+%Y%m%d%H%M%S')"

if [ ! -d ~/.claude-devc ]; then
  cp -a ~/.claude ~/.claude-devc
fi
if [ ! -f ~/.claude-devc.json ]; then
  cp -a ~/.claude.json ~/.claude-devc.json
fi
if [ ! -d ~/.codex-devc ]; then
  cp -a ~/.codex ~/.codex-devc
  cp codex-config.toml ~/.codex-devc/config.toml
fi

# disable Claude Code's background auto-updater (Homebrew installs don't
# auto-update by default, but this is a belt-and-suspenders guard)
if [ ! -f ~/.claude-devc/settings.json ]; then
  echo '{}' > ~/.claude-devc/settings.json
fi
python3 - <<'EOF'
import json, os

path = os.path.expanduser("~/.claude-devc/settings.json")
with open(path) as f:
    settings = json.load(f)
settings.setdefault("env", {})
settings["env"]["DISABLE_AUTOUPDATER"] = "1"
with open(path, "w") as f:
    json.dump(settings, f, indent=2)
    f.write("\n")
EOF

# disable Codex CLI's self-updating background daemon
if [ ! -f ~/.codex-devc/config.toml ]; then
  touch ~/.codex-devc/config.toml
fi
python3 - <<'EOF'
import os, re

path = os.path.expanduser("~/.codex-devc/config.toml")
with open(path) as f:
    content = f.read()

if re.search(r'^\s*daemon_auto_start\s*=', content, re.MULTILINE):
    pass
elif re.search(r'^\[features\]\s*$', content, re.MULTILINE):
    content = re.sub(r'(^\[features\]\s*$)', r'\1\ndaemon_auto_start = false',
                      content, count=1, flags=re.MULTILINE)
    with open(path, "w") as f:
        f.write(content)
else:
    with open(path, "a") as f:
        if content and not content.endswith("\n"):
            f.write("\n")
        f.write("\n[features]\ndaemon_auto_start = false\n")
EOF

podman build -t devc:$DATE . && podman image tag devc:$DATE devc:latest

echo "You may want to alias devc=/path/to/devcontainer/run-devc.sh in your ~/.zshrc or ~/.bashrc for ease of use"

