#!/bin/sh

# Extract all fields and format numbers, basename, and context bar split in one
# jq pass (fast on Windows Git Bash) and strip any trailing CR that a native
# Windows jq.exe may emit.
parsed=$(jq -r '
  def fmt_unit($div; $suf):
    (. / $div) as $v
    | if $v == ($v | floor) then ($v | floor | tostring) + $suf
      else
        (($v * 10 | round) as $r
        | ($r / 10 | floor | tostring) + "." + ($r % 10 | tostring) + $suf)
      end;
  def fmt_num:
    if . >= 1000000000 then fmt_unit(1000000000; "b")
    elif . >= 1000000 then fmt_unit(1000000; "m")
    elif . >= 1000 then fmt_unit(1000; "k")
    else (floor | tostring)
    end;
  def home_short($p):
    if $p == "" then ""
    else
      ($p | gsub("\\\\"; "/") | sub("/+$"; "")) as $s
      | if $s == "" then "/" else ($s | split("/") | last) end
    end;

  (.workspace.current_dir // .cwd // "") as $cwd
  | (.context_window.context_window_size // 0) as $max_ctx
  | ((.context_window.current_usage.input_tokens // 0)
      + (.context_window.current_usage.cache_read_input_tokens // 0)
      + (.context_window.current_usage.cache_creation_input_tokens // 0)) as $ctx_size
  | (if $ctx_size > 0 and $max_ctx > 0 then
      (" " + ($ctx_size | fmt_num) + " of " + ($max_ctx | fmt_num) + " ") as $t
      | (if .context_window.used_percentage != null then (.context_window.used_percentage | tonumber | round) else 0 end) as $u
      | ((($u * (($t | length) + 1) + 50) / 100) | floor) as $filled
      | (if $filled > 1 then $filled - 1 else 0 end) as $fc
      | [$t[0:$fc], $t[$fc:]]
    else
      ["", ""]
    end) as $bar
  | (.model.display_name // "") as $m
  | (.model.effort // "") as $e
  | [
      "_",
      $cwd,
      home_short($cwd),
      (.context_window.total_input_tokens // null | if . == null or . == "" then "" else (tonumber | fmt_num) end),
      (.context_window.total_output_tokens // null | if . == null or . == "" then "" else (tonumber | fmt_num) end),
      $bar[0],
      $bar[1],
      (if ($e != "" and $m != "") then ($m | sub("\\s*\\((?i:low|medium|high|xhigh|max)\\)$"; "")) else $m end),
      $e,
      (.product // ""),
      "_"
    ] | join("\n")
' 2>/dev/null)

[ -n "$parsed" ] || exit 0

{
    IFS= read -r sentinel
    IFS= read -r cwd
    IFS= read -r home_short
    IFS= read -r input_fmt
    IFS= read -r output_fmt
    IFS= read -r ctx_filled
    IFS= read -r ctx_empty
    IFS= read -r model_name
    IFS= read -r effort
    IFS= read -r product
} <<EOF
$parsed
EOF

cr=${sentinel#_}
if [ -n "$cr" ]; then
    cwd=${cwd%"$cr"}
    home_short=${home_short%"$cr"}
    input_fmt=${input_fmt%"$cr"}
    output_fmt=${output_fmt%"$cr"}
    ctx_filled=${ctx_filled%"$cr"}
    ctx_empty=${ctx_empty%"$cr"}
    model_name=${model_name%"$cr"}
    effort=${effort%"$cr"}
    product=${product%"$cr"}
fi

# Claude Code omits effort from its statusline payload; read effortLevel from
# its settings.json instead (respecting CLAUDE_CONFIG_DIR for ~/.claude-work).
if [ -z "$effort" ] && [ "$product" != "antigravity" ]; then
    claude_dir=${CLAUDE_CONFIG_DIR:-$HOME/.claude}
    effort=$(jq -r '.effortLevel // empty' "$claude_dir/settings.json" 2>/dev/null)
    [ -n "$cr" ] && effort=${effort%"$cr"}
fi

branch=""
if [ -n "$cwd" ]; then
    branch=$(git -C "$cwd" --no-optional-locks branch --show-current 2>/dev/null)
    [ -n "$cr" ] && branch=${branch%"$cr"}
fi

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

if [ -n "$input_fmt" ]; then
    left="${left}${left:+${SEP}${BAR}}${FG_CYAN}${UP_ICON} ${input_fmt}"
fi

if [ -n "$output_fmt" ]; then
    left="${left}${left:+${SEP}${BAR}}${FG_PINK}${DOWN_ICON} ${output_fmt}"
fi

if [ -n "${ctx_filled}${ctx_empty}" ]; then
    BG_FILLED="\033[48;5;30m\033[38;5;255m"
    BG_EMPTY="\033[48;5;236m\033[38;5;250m"
    ctx_bar="${ctx_filled:+${BG_FILLED}${ctx_filled}}${ctx_empty:+${BG_EMPTY}${ctx_empty}}"
    left="${left}${left:+${SEP}${BAR}}${ctx_bar}\033[0m"
fi

if [ -n "$model_name" ]; then
    left="${left}${left:+${SEP}${BAR}}${FG_DARKGREEN}${MODEL_ICON} ${model_name}"
fi

if [ -n "$effort" ]; then
    left="${left}${left:+${SEP}${BAR}}${FG_RED}${EFFORT_ICON} ${effort}"
fi

printf "%b\n" "${left}${RESET}"
