#!/usr/bin/env bash
for f in $(grep -rlE '^sops:|"sops":|^sops_version=|^\[sops\]' --exclude-dir=.git . --exclude=update-sops-files.sh); do
  sops updatekeys -y "$f"
done
