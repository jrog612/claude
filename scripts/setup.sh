#!/bin/sh
# 뼈대를 현재 폴더에 복사한다. 이미 있는 파일은 건드리지 않고 알린다.
if [ $# -lt 2 ] || [ $# -gt 3 ] || [ "${3:-devlog}" != devlog ]; then
  echo '사용: setup.sh <배포 브랜치> <통합 브랜치> [devlog]' >&2
  exit 2
fi
for name in "$1" "$2"; do
  if ! printf '%s\n' "$name" | grep -Eq '^[A-Za-z0-9][A-Za-z0-9._/-]*$'; then
    echo "브랜치 이름으로 쓸 수 없다: $name" >&2
    exit 2
  fi
done
from=$(cd "$(dirname "$0")/../skills/setup/skeleton" && pwd) || exit 1

content() {
  case $1 in
    works/rules/git.md) sed -e "s|^- \`main\`:|- \`$2\`:|" -e "s|^- \`dev\`:|- \`$3\`:|" "$from/$1" ;;
    AGENTS.md) if [ "$4" ]; then cat "$from/$1"; else sed '/^| `devlog\//d' "$from/$1"; fi ;;
    *) cat "$from/$1" ;;
  esac
}

(cd "$from" && find . -type f) | sort | while IFS= read -r file; do
  file=${file#./}
  if [ -e "$file" ] || [ -L "$file" ]; then
    echo "이미 있어 그대로 둠: $file"
    continue
  fi
  mkdir -p "$(dirname "$file")" && content "$file" "$1" "$2" "$3" > "$file" && echo "만듦: $file" || echo "만들지 못함: $file"
done
if [ "$3" ] && [ ! -e devlog ]; then
  mkdir devlog && : > devlog/.gitkeep && echo '만듦: devlog/.gitkeep'
fi
