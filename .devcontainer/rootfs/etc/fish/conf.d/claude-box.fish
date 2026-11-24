# Claude Code auth for every fish shell in the box (see /etc/profile.d/claude-box.sh).
if test -r /run/secrets/claude_token
    set -gx CLAUDE_CODE_OAUTH_TOKEN (string trim < /run/secrets/claude_token)
end
