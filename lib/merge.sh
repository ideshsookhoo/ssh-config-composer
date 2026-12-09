# shellcheck shell=bash
# Fragment discovery, ordering and rendering.

# Print fragment paths in include order. Names starting with '_' are parked.
merge_fragment_files() {
  local dir=$1 file base
  [ -d "$dir" ] || return 1
  for file in "$dir"/*.conf; do
    [ -f "$file" ] || continue
    base=$(basename -- "$file" .conf)
    case $base in
      _*) continue ;;
    esac
    printf '%s\n' "$file"
  done
  return 0
}

# A fragment is valid when it declares at least one Host or Match block.
merge_validate_fragment() {
  local file=$1 line status=1
  [ -f "$file" ] || return 1
  while IFS= read -r line || [ -n "$line" ]; do
    case $line in
      Host\ *|Match\ *) status=0; break ;;
    esac
  done <"$file"
  return "$status"
}

merge_render() {
  local dir=$1 header=$2 file name
  printf '# %s\n' "$header"
  printf '# fragments from %s\n' "$dir"
  merge_fragment_files "$dir" | while IFS= read -r file; do
    name=$(basename -- "$file" .conf)
    printf '\n# --- %s ---\n' "$name"
    sed -e 's/[[:space:]]*$//' -- "$file"
  done
}
