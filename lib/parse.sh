# shellcheck shell=bash
# Settings reader: flat `key = "value"` pairs, '#' starts a comment.

CONFIG_OUTPUT=""
CONFIG_FRAGMENTS=""
CONFIG_HEADER=""

config_trim() {
  local value=$1
  value=${value%%#*}
  value=${value#"${value%%[![:space:]]*}"}
  value=${value%"${value##*[![:space:]]}"}
  printf '%s' "$value"
}

config_load() {
  local file=$1 line key value
  [ -f "$file" ] || return 1
  while IFS= read -r line || [ -n "$line" ]; do
    line=$(config_trim "$line")
    [ -n "$line" ] || continue
    case $line in
      *=*) ;;
      *) return 2 ;;
    esac
    key=$(config_trim "${line%%=*}")
    value=$(config_trim "${line#*=}")
    value=${value#\"}
    value=${value%\"}
    case $key in
      output) CONFIG_OUTPUT=$value ;;
      fragments) CONFIG_FRAGMENTS=$value ;;
      header) CONFIG_HEADER=$value ;;
      *) return 2 ;;
    esac
  done <"$file"
  return 0
}
