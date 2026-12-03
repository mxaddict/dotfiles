#!/bin/sh
input=$(cat)

# Extract all fields in one jq pass (fast on Windows Git Bash) and strip any CR
# that a native Windows jq.exe may emit.
parsed=$(printf '%s' "$input" | jq -r '
  [
    (.workspace.current_dir // .cwd // ""),
    (.context_window.total_input_tokens // "" | tostring),
    (.context_window.total_output_tokens // "" | tostring),
    (if .context_window.used_percentage != null then (.context_window.used_percentage | tonumber | round | tostring) else "" end),
    (
      ((.context_window.current_usage.input_tokens // 0)
        + (.context_window.current_usage.cache_read_input_tokens // 0)
        + (.context_window.current_usage.cache_creation_input_tokens // 0))
      | if . > 0 then tostring else "" end
    ),
    ((.context_window.context_window_size // 0) | if . > 0 then tostring else "" end),
    (
      (.model.display_name // "") as $m
      | (.model.effort // "") as $e
      | if ($e != "" and $m != "") then ($m | sub("\\s*\\((?i:low|medium|high|xhigh|max)\\)$"; "")) else $m end
    ),
    (.model.effort // ""),
    (.product // "")
  ] | join("\n")
' 2>/dev/null | tr -d '\r')

{
    IFS= read -r cwd
    IFS= read -r input_tokens
    IFS= read -r output_tokens
    IFS= read -r used_pct
    IFS= read -r ctx_size
    IFS= read -r max_ctx
    IFS= read -r model_name
    IFS= read -r effort
    IFS= read -r product
} <<EOF
$parsed
EOF

# Claude Code omits effort from its statusline payload; read effortLevel from
# its settings.json instead (respecting CLAUDE_CONFIG_DIR for ~/.claude-work).
if [ -z "$effort" ] && [ "$product" != "antigravity" ]; then
    claude_dir=${CLAUDE_CONFIG_DIR:-$HOME/.claude}
    effort=$(jq -r '.effortLevel // empty' "$claude_dir/settings.json" 2>/dev/null | tr -d '\r')
fi

branch=""
home_short=""
if [ -n "$cwd" ]; then
    branch=$(git -C "$cwd" --no-optional-locks branch --show-current 2>/dev/null | tr -d '\r')
    cwd_posix=$(printf '%s' "$cwd" | tr '\\' '/')
    home_short=$(basename "$cwd_posix")
fi

# Format number with k/m/b suffix
fmt_num() {
    n=$1
    if [ "$n" -ge 1000000000 ]; then
        echo "$n 1000000000 b" | awk '{v=$1/$2; if(v==int(v)) printf "%db\n",v; else printf "%.1fb\n",v}'
    elif [ "$n" -ge 1000000 ]; then
        echo "$n 1000000 m" | awk '{v=$1/$2; if(v==int(v)) printf "%dm\n",v; else printf "%.1fm\n",v}'
    elif [ "$n" -ge 1000 ]; then
        echo "$n 1000 k" | awk '{v=$1/$2; if(v==int(v)) printf "%dk\n",v; else printf "%.1fk\n",v}'
    else printf "%d" "$n"; fi
}

# Foreground colors (bright)
FG_BLUE="\033[38;5;75m"      # bright blue    — dir segment
FG_PURPLE="\033[38;5;141m"   # bright purple  — git branch segment
FG_CYAN="\033[38;5;117m"     # bright cyan    — input tokens
FG_PINK="\033[38;5;213m"     # bright pink    — output tokens
FG_RED="\033[38;5;204m"      # bright coral red — effort segment
FG_DARKGREEN="\033[38;5;83m" # bright green   — model segment
SEP="\033[38;5;244m"         # mid separator
RESET="\033[0m"

# Nerd Font icons — vim/lualine style
DIR_ICON=    #  file (buffer icon)
BRANCH_ICON= #  git branch
UP_ICON=     #  arrow-up (in tokens)
DOWN_ICON=   #  arrow-down (out tokens)
MODEL_ICON=  #  android (model)
EFFORT_ICON= #  bolt (effort)
BAR=" | "

# Build segments
left=""

if [ -n "$home_short" ]; then
    left="${left}${FG_BLUE}${DIR_ICON} ${home_short}"
fi

if [ -n "$branch" ]; then
    left="${left}${left:+${SEP}${BAR}}${FG_PURPLE}${BRANCH_ICON} ${branch}"
fi

if [ -n "$input_tokens" ]; then
    left="${left}${left:+${SEP}${BAR}}${FG_CYAN}${UP_ICON} $(fmt_num "$input_tokens")"
fi

if [ -n "$output_tokens" ]; then
    left="${left}${left:+${SEP}${BAR}}${FG_PINK}${DOWN_ICON} $(fmt_num "$output_tokens")"
fi

if [ -n "$ctx_size" ] && [ -n "$max_ctx" ]; then
    max_fmt=$(fmt_num "$max_ctx")
    ctx_text=" $(fmt_num "$ctx_size") of ${max_fmt} "
    ctx_len=${#ctx_text}
    used_int=${used_pct:-0}
    filled=$(((used_int * (ctx_len + 1) + 50) / 100))
    BG_FILLED="\033[48;5;30m\033[38;5;255m"
    BG_EMPTY="\033[48;5;236m\033[38;5;250m"
    ctx_bar=""
    i=0
    while [ $i -lt $ctx_len ]; do
        ch=$(printf '%s' "$ctx_text" | cut -c$((i + 1)))
        if [ $((i + 1)) -lt $filled ]; then ctx_bar="${ctx_bar}${BG_FILLED}${ch}"; else ctx_bar="${ctx_bar}${BG_EMPTY}${ch}"; fi
        i=$((i + 1))
    done
    left="${left}${left:+${SEP}${BAR}}${ctx_bar}\033[0m"
fi

if [ -n "$model_name" ]; then
    left="${left}${left:+${SEP}${BAR}}${FG_DARKGREEN}${MODEL_ICON} ${model_name}"
fi

if [ -n "$effort" ]; then
    left="${left}${left:+${SEP}${BAR}}${FG_RED}${EFFORT_ICON} ${effort}"
fi

printf "%b\n" "${left}${RESET}"
