# Claude Code auth for every shell in the box: long-lived token from `claude setup-token`, kept on
# the Mac in ~/.config/claude-box/claude_token (mounted read-only). No login stored in the box.
if [ -r /run/secrets/claude_token ]; then
  CLAUDE_CODE_OAUTH_TOKEN=$(tr -d ' \r\n' < /run/secrets/claude_token)
  export CLAUDE_CODE_OAUTH_TOKEN
fi
