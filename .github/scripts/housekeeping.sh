#!/usr/bin/env bash
# 仓库维护：按设备 tag 前缀隔离，release 各留最新 5 个，workflow runs 保留最近 8 次完成的。
# （2026-12-31 重构时补全：原三份 workflow 中 runs 清理段因历次编辑丢失，只剩注释行）
# 用法: housekeeping.sh <device_prefix>
set -euo pipefail
PREFIX="${1:?usage: housekeeping.sh <device_prefix>}"

echo "=== 现有 release（本设备前缀 ${PREFIX}） ==="
gh release list --limit 100 --json tagName,createdAt \
  --jq ".[] | select(.tagName | startswith(\"$PREFIX\")) | .tagName + \"  \" + .createdAt"

KEEP=5
gh release list --limit 100 --json tagName,createdAt \
  --jq "[.[] | select(.tagName | startswith(\"$PREFIX\"))] | sort_by(.createdAt) | reverse | .[$KEEP:] | .[].tagName" > /tmp/old-tags.txt

while IFS= read -r tag; do
  [ -z "$tag" ] && continue
  echo "删除本设备旧 release: $tag"
  gh release delete "$tag" --yes --cleanup-tag || echo "警告：$tag 删除失败，跳过"
done < /tmp/old-tags.txt

echo "=== 清理旧 workflow runs（已完成，保留最近 8 次） ==="
for id in $(gh run list --limit 100 --json databaseId,status \
      --jq '[.[] | select(.status == "completed")] | .[8:] | .[].databaseId'); do
  echo "删除旧 run: $id"
  gh run delete "$id" --yes || echo "警告：run $id 删除失败，跳过"
done
