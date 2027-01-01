#!/bin/sh
# 이슈와 티켓의 번호를 매기고, 잡까지 현황을 점검한다. 사용법은 아래 usage에 있다.
LC_ALL=C
export LC_ALL

usage() {
  cat >&2 <<'USAGE'
work.sh                        열린 작업의 현황과 전체 점검 (문제가 있으면 종료 코드 1)
work.sh ready simple           지금 시작할 수 있는 단순 티켓
work.sh ready I-0001           지금 시작할 수 있는 그 이슈의 티켓
work.sh next issue             다음 이슈 번호
work.sh next simple            다음 단순 티켓 번호
work.sh next I-0001            그 이슈의 다음 티켓 번호
work.sh next hotfix <slug>     다음 핫픽스 번호
USAGE
  exit 2
}

die() { echo "$1" >&2; exit 1; }

id_of() {
  case $1 in
    issue) printf '%s\n' "$2" | sed -nE 's/^(I-[0-9]{4})-.+$/\1/p' ;;
    ticket) printf '%s\n' "$2" | sed -nE -e '/^TH-[a-z0-9]+(-[a-z0-9]+)*-[0-9]{4}$/p' \
      -e 's/^(TI-[0-9]{4}-[0-9]{3}|TD-[0-9]{4})-.+$/\1/p' ;;
  esac
}

# 머리 항목(첫 '## ' 앞의 '- 이름: 값') 가운데 상태, 의존, 대상, 근거를 탭으로 잇는다.
head_of() {
  [ -f "$1" ] || { printf '?\t\t\t'; return; }
  awk '
    /^## / { exit }
    /^- [^:]+:/ { k = $0; sub(/^- /, "", k); sub(/:.*/, "", k)
      x = $0; sub(/^[^:]*:[ \t]*/, "", x); sub(/[ \t\r]+$/, "", x); gsub(/\t/, " ", x); v[k] = x }
    END { printf "%s\t%s\t%s\t%s", (v["상태"] == "" ? "?" : v["상태"]), v["의존"], v["대상"], v["근거"] }
  ' "$1"
}

# 종류, 번호, 보관 여부, 상태, 의존, 대상, 근거, 경로. J는 잡, P는 문제다.
rows() {
  for kind in issue ticket; do
    for dir in work/${kind}s/*/ work/${kind}s/closed/*/; do
      dir=${dir%/}
      name=${dir##*/}
      [ -d "$dir" ] && [ "$name" != closed ] || continue
      id=$(id_of $kind "$name")
      if [ -z "$id" ]; then
        printf 'P\t%s: 이름이 번호 형식에 맞지 않는다\n' "$dir"
        continue
      fi
      case $dir in */closed/*) closed=1 ;; *) closed=0 ;; esac
      printf '%s\t%s\t%s\t%s\t%s\n' $kind "$id" $closed "$(head_of "$dir/$kind.md")" "$dir"
      case $id in
        I-*) files='progress.md questions.md context/INDEX.md' ;;
        TH-*) files= ;;
        *) files='progress.md note.md' ;;
      esac
      for f in $files; do
        [ -f "$dir/$f" ] || printf 'P\t%s: %s가 없다\n' "$dir" "$f"
      done
    done
  done | sort -t "$(printf '\t')" -k1,1 -k2,2
  jobs
}

# 잡의 항목 하나를 읽는다.
job_field() {
  sed -nE -e '/^## /q' -e "s/^- $2:[[:space:]]*(.*[^[:space:]])[[:space:]]*\$/\1/p" "$1/job.md"
}

jobs() {
  for dir in work/jobs/*/; do
    dir=${dir%/}
    slug=${dir##*/}
    [ -d "$dir" ] || continue
    if [ ! -f "$dir/job.md" ]; then
      printf 'P\t%s: job.md가 없다\n' "$dir"
      continue
    fi
    state=$(job_field "$dir" 상태)
    type=$(job_field "$dir" 종류)
    open=$(grep -lE '^- 상태: (대기 중|작업 중)[[:space:]]*$' "$dir"/runs/*/run.md 2>/dev/null | wc -l | tr -d ' ')
    printf 'J\t%s\t%s\t%s\t%s\t%s\n' "$slug" "$state" "$type" "$(job_field "$dir" 언제)" "$open"
    case $state in 정지|구동\ 중) ;; *) printf 'P\t%s: 상태가 정지, 구동 중 중 하나가 아니다\n' "$dir" ;; esac
    case $type in
      트리거) own=triggers.md other=scheduled.md ;;
      스케줄) own=scheduled.md other=triggers.md ;;
      *) printf 'P\t%s: 종류가 스케줄, 트리거 중 하나가 아니다\n' "$dir"; continue ;;
    esac
    listed=0
    grep -qF "| \`$slug\` |" "work/jobs/$own" 2>/dev/null && listed=1
    case $listed:$state in
      0:구동\ 중) printf 'P\t%s: 구동 중인데 %s에 없다\n' "$dir" "$own" ;;
      1:정지) printf 'P\t%s: 정지인데 %s에 있다\n' "$dir" "$own" ;;
    esac
    ! grep -qF "| \`$slug\` |" "work/jobs/$other" 2>/dev/null || printf 'P\t%s: %s 잡인데 %s에 있다\n' "$dir" "$type" "$other"
  done
  for list in triggers.md scheduled.md; do
    [ -f "work/jobs/$list" ] || continue
    sed -nE 's/^\| `([^`]+)` \|.*/\1/p' "work/jobs/$list" | while IFS= read -r slug; do
      [ -d "work/jobs/$slug" ] || printf 'P\twork/jobs/%s: 없는 잡 %s이(가) 있다\n' "$list" "$slug"
    done
  done
}

report() {
  rows | awk -F '\t' -v mode="$1" -v scope="$2" '
    function bad(m) { problems = problems "- " m "\n" }
    function issue_of(id) { return id ~ /^TI-/ ? "I-" substr(id, 4, 4) : "simple" }
    function deps_of(s, out,   n, re) {
      n = 0
      re = "TI-[0-9][0-9][0-9][0-9]-[0-9][0-9][0-9]|TD-[0-9][0-9][0-9][0-9]"
      while (match(s, re)) { out[++n] = substr(s, RSTART, RLENGTH); s = substr(s, RSTART + RLENGTH) }
      return n
    }
    function waiting(id,   d, n, i, out) {
      n = deps_of(deps[id], d)
      for (i = 1; i <= n; i++)
        if (!(closed[d[i]] && state[d[i]] == "완료")) out = out (out == "" ? "" : ", ") d[i]
      return out
    }
    function line(id,   w, name) {
      w = waiting(id); name = path[id]; sub(/.*\//, "", name)
      return "- " name " | " state[id] " | 대상: " target[id] (w == "" ? "" : " | 기다리는 것: " w)
    }
    function reaches(from, goal,   d, n, i) {
      n = deps_of(deps[from], d)
      for (i = 1; i <= n; i++) {
        if (d[i] == goal) return 1
        if (!(d[i] in seen)) { seen[d[i]] = 1; if (reaches(d[i], goal)) return 1 }
      }
      return 0
    }
    function check(id,   at, iss, n, i, d) {
      at = path[id]; iss = issue_of(id)
      if (iss != "simple" && !(iss in path)) bad(at ": 이슈 " iss "이(가) 없다")
      else if (iss != "simple" && closed[iss] && !closed[id]) bad(at ": 끝난 이슈 " iss "에 열린 티켓이 있다")
      if (target[id] == "") bad(at ": \047대상\047이 없다")
      if (basis[id] == "") bad(at ": \047근거\047가 없다")
      n = deps_of(deps[id], d)
      if (!n && deps[id] != "없음") bad(at ": \047의존\047이 없거나 형식이 다르다")
      for (i = 1; i <= n; i++) {
        if (!(d[i] in path)) bad(at ": 없는 티켓 " d[i] "에 의존한다")
        else if (issue_of(d[i]) != iss) bad(at ": 다른 묶음의 티켓 " d[i] "에 의존한다")
        else if (!closed[id] && state[d[i]] == "폐기") bad(at ": 폐기된 티켓 " d[i] "에 의존한다")
      }
      split("", seen)
      if (reaches(id, id)) bad(at ": 의존이 돌고 돈다")
    }
    $1 == "P" { bad($2); next }
    $1 == "J" { jobs = jobs "- " $2 " | " $3 " | " $4 ": " $5 ($6 ? " | 끝나지 않은 런 " $6 "개" : "") "\n"; next }
    {
      if ($2 in path) bad($2 ": 번호가 겹친다"); else order[++count] = $2
      kind[$2] = $1; closed[$2] = $3; state[$2] = $4; deps[$2] = $5; target[$2] = $6; basis[$2] = $7; path[$2] = $8
      if ($4 !~ /^(대기 중|작업 중|완료|폐기)$/) bad($8 ": 상태가 대기 중, 작업 중, 완료, 폐기 중 하나가 아니다")
      else if ($3 != ($4 ~ /^(완료|폐기)$/)) bad($8 ": 상태 \047" $4 "\047와 놓인 자리가 맞지 않는다")
    }
    END {
      if (mode == "ready") {
        for (i = 1; i <= count; i++) {
          id = order[i]
          if (kind[id] == "ticket" && id !~ /^TH-/ && issue_of(id) == scope && !closed[id] && state[id] == "대기 중" && waiting(id) == "") { print line(id); found = 1 }
        }
        if (!found) print "시작할 수 있는 티켓이 없다"
        exit 0
      }
      for (i = 1; i <= count; i++) {
        id = order[i]
        if (kind[id] != "ticket" || id ~ /^TH-/) continue
        check(id); total[issue_of(id)]++; finished[issue_of(id)] += closed[id]
      }
      print "# 열린 이슈"
      for (i = 1; i <= count; i++) {
        id = order[i]
        if (kind[id] != "issue" || closed[id]) continue
        name = path[id]; sub(/.*\//, "", name)
        print "- " name " | " state[id] " | 티켓 " (finished[id] + 0) "/" (total[id] + 0)
      }
      print "\n# 열린 티켓"
      for (i = 1; i <= count; i++) if (kind[order[i]] == "ticket" && !closed[order[i]]) print line(order[i])
      if (jobs != "") printf "\n# 잡\n%s", jobs
      if (problems == "") { print "\n문제 없음"; exit 0 }
      printf "\n# 문제\n%s", problems
      exit 1
    }'
}

# 접두사와 자릿수를 받아, 이미 쓴 가장 큰 번호의 다음을 낸다.
next_id() {
  rows | awk -F '\t' -v p="$1" -v width="$2" '
    ($1 == "issue" || $1 == "ticket") && index($2, p) == 1 {
      n = substr($2, length(p) + 1)
      if (n ~ /^[0-9]+$/ && n + 0 > max) max = n + 0
    }
    END { printf "%s%0" width "d\n", p, max + 1 }'
}

check_scope() {
  [ "$1" = simple ] && return
  printf '%s\n' "$1" | grep -Eq '^I-[0-9]{4}$' || usage
  for d in work/issues/"$1"-* work/issues/closed/"$1"-*; do
    [ -d "$d" ] && return
  done
  die "$1: 없는 이슈다"
}

root=$(git rev-parse --show-toplevel 2>/dev/null) || root=.
cd "$root" || exit 1
[ ! -d works/issues ] || die '옛 이름인 works/가 있다. work/로 옮긴다. 방법은 플러그인 README의 갱신에 있다'
[ -d work ] || die "work/ 폴더가 없다: $PWD"

case "$#:$1" in
  0:) report status ;;
  2:ready) check_scope "$2"; report ready "$2" ;;
  2:next)
    case $2 in
      issue) next_id I- 4 ;;
      simple) next_id TD- 4 ;;
      *) check_scope "$2"; next_id "TI-${2#I-}-" 3 ;;
    esac ;;
  3:next)
    [ "$2" = hotfix ] || usage
    printf '%s\n' "$3" | grep -Eq '^[a-z0-9]+(-[a-z0-9]+)*$' || die 'slug는 영문 소문자, 숫자, 붙임표로 쓴다'
    next_id "TH-$3-" 4 ;;
  *) usage ;;
esac
