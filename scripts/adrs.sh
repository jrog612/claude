#!/bin/sh
# ADR의 버전을 매기고 의존성을 추적한다. 사용법은 아래 usage에 있다.
LC_ALL=C
export LC_ALL

# slug는 숫자만으로 된 마디로 끝나지 않는다.
id='ADR-([a-z0-9]+-)*[a-z0-9]*[a-z][a-z0-9]*'

usage() {
  cat >&2 <<'USAGE'
adrs.sh                  전체 점검 (문제가 있으면 종료 코드 1)
adrs.sh <대상>...         대상에 의존하는 것을 모두 보여 준다
                         대상: ADR-<slug>, docs/spec/제목.md
adrs.sh next ADR-<slug>  그 ADR의 다음 버전 이름
USAGE
  exit 2
}

# 머리 항목(첫 '## ' 앞의 '- 이름: 값') 가운데 주어진 이름들의 값을 탭으로 잇는다.
head_of() {
  file=$1
  shift
  awk -v names="$(IFS=,; echo "$*")" '
    /^## / { exit }
    /^- [^:]+:/ { k = $0; sub(/^- /, "", k); sub(/:.*/, "", k)
      x = $0; sub(/^[^:]*:[ \t]*/, "", x); sub(/[ \t\r]+$/, "", x); gsub(/\t/, " ", x); v[k] = x }
    END { n = split(names, a, ","); for (i = 1; i <= n; i++) printf "%s%s", (i > 1 ? "\t" : ""), v[a[i]] }
  ' "$file"
}

# A는 ADR, L은 기획과 명세, I는 색인의 줄, M은 ADR의 이름을 적은 다른 줄, P는 문제다.
rows() {
  find docs -path docs/ADRs -prune -o -type f -name '*.md' -print | sort | while IFS= read -r file; do
    printf 'L\t%s\t%s\n' "$file" "$(head_of "$file" 의존 상태 구현)"
    head_of "$file" 구현 | tr ',' '\n' | sed -E 's/^[ `]+//; s/[ `]+$//' | while IFS= read -r path || [ -n "$path" ]; do
      [ -z "$path" ] || [ "$path" = 없음 ] || [ -e "$path" ] || printf 'P\t%s: 구현 경로 %s이(가) 없다\n' "$file" "$path"
    done
  done
  for file in docs/ADRs/*.md docs/ADRs/closed/*.md; do
    [ -f "$file" ] && [ "$file" != docs/ADRs/index.md ] || continue
    name=$(printf '%s\n' "${file##*/}" | sed -nE "s/^($id)-([0-9]+)\.md\$/\1	\3/p")
    if [ -z "$name" ]; then
      printf 'P\t%s: 이름이 ADR-<slug>-<버전>.md 형식이 아니다\n' "$file"
      continue
    fi
    case $file in */closed/*) closed=1 ;; *) closed=0 ;; esac
    printf 'A\t%s\t%s\t%s\t%s\n' "$name" $closed "$file" "$(head_of "$file" 상태 의존 구현)"
  done
  if [ -f docs/ADRs/index.md ]; then
    sed -nE 's/^- (ADR-[^: ]+): *`?([^ `]+)`? *$/I	\1	\2/p' docs/ADRs/index.md
  else
    printf 'P\tdocs/ADRs/index.md가 없다\n'
  fi
  if git rev-parse --git-dir >/dev/null 2>&1; then where=--untracked; else where=--no-index; fi
  git -c core.quotepath=off grep $where -nIE '(^|[^A-Za-z0-9_-])ADR-[a-z0-9]' -- . \
    ':(exclude)docs/ADRs' ':(exclude)devlog' ':(exclude)changelog' ':(exclude)references/outputs' \
    ':(exclude,glob)work/*/closed/**' ':(exclude,glob)work/issues/*/context/**' \
    ':(exclude,glob)work/jobs/*/contexts/**' ':(exclude,glob)work/jobs/*/runs/**' 2>/dev/null |
    tr '\t' ' ' | sed 's/^/M	/'
}

report() {
  rows | TARGETS=$1 awk -F '\t' '
    function bad(m) { problems = problems "- " m "\n" }
    function ids_of(s, out,   n, before, id) {
      n = 0; before = ""
      while (match(s, /ADR-[a-z0-9]+(-[a-z0-9]+)*/)) {
        if (RSTART > 1) before = substr(s, RSTART - 1, 1)
        id = substr(s, RSTART, RLENGTH); s = substr(s, RSTART + RLENGTH)
        sub(/(-[0-9]+)+$/, "", id)
        if (before !~ /[A-Za-z0-9_-]/ && id ~ /^ADR-/) out[++n] = id
        before = "x"
      }
      return n
    }
    function docs_of(s, out,   n, m, a, i) {
      n = 0; m = split(s, a, ",")
      for (i = 1; i <= m; i++) {
        gsub(/^[ `]+|[ `]+$/, "", a[i])
        if (a[i] ~ /^docs\//) out[++n] = a[i]
      }
      return n
    }
    # ADR과 문서 경로를 모두 모은다.
    function refs_of(s, out,   n, m, d, i) {
      n = ids_of(s, out)
      m = docs_of(s, d); for (i = 1; i <= m; i++) out[++n] = d[i]
      return n
    }
    # 이미 영향권에 든 것만 이어 적는다.
    function hits(s,   d, n, i, out) {
      n = refs_of(s, d)
      for (i = 1; i <= n; i++) if (d[i] in hit) out = out (out == "" ? "" : ", ") d[i]
      return out
    }
    function depends(at, s, proposal,   d, n, i) {
      n = docs_of(s, d)
      for (i = 1; i <= n; i++) {
        if (d[i] ~ /^docs\/ADRs\//) bad(at ": ADR은 경로가 아니라 ADR-<slug>로 적는다")
        else if (!(d[i] in active)) bad(at ": 없는 문서 " d[i] "에 의존한다")
      }
      if (!refs_of(s, d) && s != "없음") bad(at ": \047의존\047이 없거나 형식이 다르다")
      n = ids_of(s, d)
      for (i = 1; i <= n; i++) {
        if (d[i] in active || (proposal && dstate[d[i]] == "제안됨")) continue
        bad(at ": " (d[i] in dstate ? "활성이 아닌(" dstate[d[i]] ")" : "없는") " " d[i] "에 의존한다")
      }
    }
    function base(p) { sub(/.*\//, "", p); return p }
    $1 == "P" { bad($2); next }
    $1 == "L" { item[++np] = $2; deps[np] = $3; state[np] = $4; impl[np] = $5; active[$2] = 1; nl++; next }
    $1 == "A" {
      name = $2 "-" $3
      if (name in seen) bad(name ": 버전이 겹친다")
      seen[name] = 1
      if ($6 !~ /^(제안됨|활성|대체됨|폐기)$/) bad($5 ": \047상태\047가 제안됨, 활성, 대체됨, 폐기 중 하나가 아니다")
      else if ($4 != ($6 ~ /^(대체됨|폐기)$/)) bad($5 ": 상태 \047" $6 "\047와 놓인 자리가 맞지 않는다")
      if ($6 == "활성") {
        if ($2 in active) { bad($2 ": 활성인 버전이 둘 이상이다"); next }
        item[++np] = $2; deps[np] = $7; state[np] = "활성"; impl[np] = $8; active[$2] = 1; path[$2] = $5; nd++
      } else if ($6 == "제안됨") { prop[++nprop] = $5; propdeps[nprop] = $7 }
      else ngone++
      if ($6 == "활성" || dstate[$2] !~ /^(활성|제안됨)$/) dstate[$2] = $6
      next
    }
    $1 == "I" {
      if ($2 in listed) bad("docs/ADRs/index.md: " $2 "이(가) 두 번 있다")
      listed[$2] = $3; next
    }
    $1 == "M" {
      file = $2; sub(/:.*/, "", file); rest = substr($2, length(file) + 2)
      num = rest; sub(/:.*/, "", num); rest = substr(rest, length(num) + 2)
      if ((file in active) && rest ~ /^- 의존:/) next
      mfile[++nm] = file; mline[nm] = num; mtext[nm] = rest
    }
    function show(i) {
      print "- " (item[i] in path ? path[item[i]] : item[i]) " | " (hit[item[i]] == "대상" ? "대상" : "의존: " hits(deps[i])) " | 상태: " state[i] (impl[i] == "" ? "" : " | 구현: " impl[i])
    }
    function trace(   q, n, i, grew) {
      n = split(targets, q, "\n")
      for (i = 1; i <= n; i++) {
        if (!(q[i] in active)) { print q[i] ": " (q[i] in dstate ? "활성이 아닌 ADR이다 (" dstate[q[i]] ")" : "없는 ADR이나 문서다"); return 1 }
        hit[q[i]] = "대상"
      }
      do {
        grew = 0
        for (i = 1; i <= np; i++) if (!(item[i] in hit) && hits(deps[i]) != "") { hit[item[i]] = 1; grew = 1 }
      } while (grew)
      print "# ADR"
      for (i = 1; i <= np; i++) if (item[i] in hit && item[i] in path) show(i)
      for (i = 1; i <= nprop; i++) if (hits(propdeps[i]) != "") print "- " prop[i] " | 의존: " hits(propdeps[i]) " | 상태: 제안됨"
      print "\n# 기획과 명세"
      for (i = 1; i <= np; i++) if (item[i] in hit && !(item[i] in path)) show(i)
      print "\n# 이름을 적은 다른 곳"
      for (i = 1; i <= nm; i++) if (hits(mtext[i]) != "") print "- " mfile[i] ":" mline[i] ": " mtext[i]
      print "\n적힌 의존만 찾은 결과다. 적히지 않은 의존은 내용을 읽어 확인한다."
      return 0
    }
    END {
      targets = ENVIRON["TARGETS"]
      if (targets != "") exit trace()
      for (i = 1; i <= np; i++) {
        at = item[i] in path ? path[item[i]] : item[i]
        if (!(item[i] in path) && at !~ /^docs\/(plans|spec)\//) { bad(at ": docs/plans, docs/spec, docs/ADRs 가운데 한 곳에 두어야 한다"); continue }
        depends(at, deps[i], 0)
        if (impl[i] == "" && at !~ /^docs\/plans\//) bad(at ": \047구현\047이 없다")
        if (item[i] in path) {
          if (!(item[i] in listed)) bad("docs/ADRs/index.md: 활성인 " item[i] "이(가) 없다")
          else if (listed[item[i]] != base(at)) bad("docs/ADRs/index.md: " item[i] "이(가) 활성 버전 " base(at) "을(를) 가리키지 않는다")
          continue
        }
        if (state[i] !~ /^(구상|확정|반영)$/) bad(at ": \047상태\047가 구상, 확정, 반영 중 하나가 아니다")
        if (state[i] == "확정") wait = wait "- " at "\n"
      }
      for (name in listed) if (!(name in active)) bad("docs/ADRs/index.md: " name "은(는) 활성이 아니다")
      for (i = 1; i <= nprop; i++) { depends(prop[i], propdeps[i], 1); asked = asked "- " prop[i] "\n" }
      for (i = 1; i <= nm; i++) {
        n = ids_of(mtext[i], d)
        for (k = 1; k <= n; k++) {
          if (mfile[i] ~ /^src\//) bad(mfile[i] ":" mline[i] ": 코드에 ADR의 이름 " d[k] "이(가) 적혀 있다")
          else if (!(d[k] in active)) bad(mfile[i] ":" mline[i] ": " (d[k] in dstate ? "활성이 아닌(" dstate[d[k]] ")" : "없는") " " d[k] "을(를) 가리킨다")
        }
      }
      print "활성 ADR " (nd + 0) "개, 보관한 ADR " (ngone + 0) "개, 기획과 명세 " (nl + 0) "개"
      if (asked != "") printf "\n# 승인을 기다리는 ADR (효력 없음)\n%s", asked
      if (wait != "") printf "\n# 코드에 반영할 문서\n%s", wait
      if (problems == "") { print "\n문제 없음"; exit 0 }
      printf "\n# 문제\n%s", problems
      exit 1
    }'
}

root=$(git rev-parse --show-toplevel 2>/dev/null) || root=.
cd "$root" || exit 1
[ -d docs/ADRs ] || { echo "docs/ADRs/ 폴더가 없다: $PWD" >&2; exit 1; }

if [ "$1" = next ]; then
  [ $# = 2 ] && printf '%s\n' "$2" | grep -Eq "^$id\$" || usage
  for f in docs/ADRs/"$2"-*.md docs/ADRs/closed/"$2"-*.md; do
    f=${f##*/}
    f=${f%.md}
    echo "${f#"$2"-}"
  done | awk -v p="$2" '/^[0-9]+$/ && $0 + 0 > m { m = $0 + 0 } END { print p "-" m + 1 }'
  exit
fi
targets=
for a in "$@"; do
  printf '%s\n' "$a" | grep -Eq "^($id|docs/.+\.md)\$" || usage
  targets=${targets:+$targets
}$a
done
report "$targets"
