# Solace prompt: dim path, teal chevron. Uses ANSI cyan so it follows the terminal's phase palette.
if [ -n "${BASH_VERSION:-}" ] && [ -n "${PS1:-}" ] && [ -z "${SOLACE_NO_PROMPT:-}" ]; then
  PS1='\[\e[2m\]\w\[\e[0m\] \[\e[36m\]❯\[\e[0m\] '
fi
