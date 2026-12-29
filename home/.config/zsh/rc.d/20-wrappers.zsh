# ghq wrapper: register cloned repos in zoxide
function ghq() {
  command ghq "$@"
  local exit_code=$?
  if [[ "$1" == "get" && $exit_code -eq 0 ]]; then
    local repo="${@[-1]}"
    local full_path
    full_path=$(command ghq list --full-path "$repo" 2>/dev/null | head -1)
    [[ -n "$full_path" ]] && zoxide add "$full_path"
  fi
  return $exit_code
}

# yazi quick wrapper
function y() {
	local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
	yazi "$@" --cwd-file="$tmp"
	IFS= read -r -d '' cwd < "$tmp"
	[ -n "$cwd" ] && [ "$cwd" != "$PWD" ] && builtin cd -- "$cwd"
	rm -f -- "$tmp"
}
