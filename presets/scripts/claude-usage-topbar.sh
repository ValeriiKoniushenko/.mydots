#!/usr/bin/env bash
# Prints: Claude: 5h X% | 7d Y%
# Usage: claude-usage.sh            -> percent used
#        claude-usage.sh --left     -> percent remaining
#        claude-usage.sh --reset    -> also show reset times
# Needs: curl, jq, and a logged-in Claude Code.

LEFT=0; RESET=0
for a in "$@"; do
  [ "$a" = "--left" ] && LEFT=1
  [ "$a" = "--reset" ] && RESET=1
done

TOKEN=$(jq -r '.claudeAiOauth.accessToken' ~/.claude/.credentials.json 2>/dev/null)
[ -z "$TOKEN" ] || [ "$TOKEN" = "null" ] && { echo "Claude: no token"; exit 1; }

curl -s --max-time 10 https://api.anthropic.com/api/oauth/usage \
  -H "Authorization: Bearer $TOKEN" \
  -H "anthropic-beta: oauth-2025-04-20" \
| jq -r --argjson left "$LEFT" --argjson reset "$RESET" '
  def fmt:
    if . == null or .utilization == null then "?" else
      (.utilization | round) as $u
      | (if $left == 1 then 100 - $u else $u end | tostring) + "%"
      + (if $reset == 1 and .resets_at then
          " (" + (.resets_at | sub("\\.[0-9]+";"") | sub("\\+00:00$";"Z")
          | fromdateiso8601 | strflocaltime("%a %H:%M")) + ")"
        else "" end)
    end;
  if .five_hour == null and .seven_day == null then "Claude: n/a"
  else "Claude: 5h \(.five_hour | fmt) | 7d \(.seven_day | fmt)" end'
