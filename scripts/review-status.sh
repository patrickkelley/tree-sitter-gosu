review_status() {
  local log_file="$1"
  local token="$2"
  local normalized

  normalized=$(sed -r 's/\x1B\[[0-9;]*[a-zA-Z]//g' "$log_file")

  if grep -qx -- "${token}: CLEAN" <<<"$normalized"; then
    echo clean
  elif grep -qx -- "${token}: ISSUES" <<<"$normalized"; then
    echo issues
  else
    echo unknown
  fi
}
