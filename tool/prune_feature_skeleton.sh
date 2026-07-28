#!/usr/bin/env bash
# Убирает за scaffold_feature.sh папки «на будущее», которых у фичи не оказалось.
#
# Usage: tool/prune_feature_skeleton.sh lib/features/<feature_name>
#
# Что делает:
#   1. удаляет папки, внутри которых нет ни одного непустого файла
#      (то есть только пустые _barrel.dart, оставшиеся от скаффолда);
#   2. вычищает из оставшихся барелей export'ы на удалённые файлы —
#      иначе dart analyze падает на несуществующем экспорте.
#
# Идемпотентен и безопасен: работает только внутри переданной папки фичи,
# непустые файлы не трогает.

set -euo pipefail

if [ "$#" -ne 1 ]; then
  echo "Usage: $0 lib/features/<feature_name>" >&2
  exit 1
fi

ROOT="${1%/}"

if [ ! -d "$ROOT" ]; then
  echo "error: '$ROOT' is not a directory" >&2
  exit 1
fi

# Проходы повторяются до неподвижной точки: удаление папки опустошает барел
# родителя, и тот становится кандидатом на удаление уже на следующем круге.
pass=0
while :; do
  pass=$((pass + 1))
  changed_any=0

  # 1. Папки без единого непустого файла — снизу вверх.
  while IFS= read -r dir; do
    [ -d "$dir" ] || continue
    if [ -z "$(find "$dir" -type f ! -empty -print -quit)" ]; then
      rm -rf "$dir"
      echo "remove $dir"
      changed_any=1
    fi
  done < <(find "$ROOT" -type d -depth)

  [ -d "$ROOT" ] || { echo "скелет оказался пустым, удалён целиком: $ROOT"; exit 0; }

  # 2. Битые export'ы в оставшихся барелях.
  while IFS= read -r barrel; do
    dir="$(dirname "$barrel")"
    tmp="$(mktemp)"
    changed=0
    while IFS= read -r line || [ -n "$line" ]; do
      target="$(printf '%s' "$line" | sed -nE "s/^export '(.*)';[[:space:]]*$/\1/p")"
      if [ -n "$target" ] && [ ! -e "$dir/$target" ]; then
        changed=1
        continue
      fi
      printf '%s\n' "$line" >>"$tmp"
    done <"$barrel"
    if [ "$changed" -eq 1 ]; then
      mv "$tmp" "$barrel"
      echo "clean  $barrel"
      changed_any=1
    else
      rm -f "$tmp"
    fi
  done < <(find "$ROOT" -type f -name '_barrel.dart')

  [ "$changed_any" -eq 0 ] && break
  [ "$pass" -gt 20 ] && { echo "error: не сошлось за 20 проходов" >&2; exit 1; }
done

echo "Готово: $ROOT (проходов: $pass)"
