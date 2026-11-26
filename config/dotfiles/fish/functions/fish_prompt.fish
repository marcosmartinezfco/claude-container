function fish_prompt --description 'Write out the prompt'
    set -l last_status $status

    # Add a blank line before the prompt
    echo

    # Git prompt settings
    if not set -q __fish_git_prompt_show_informative_status
        set -g __fish_git_prompt_show_informative_status 1
    end
    if not set -q __fish_git_prompt_hide_untrackedfiles
        set -g __fish_git_prompt_hide_untrackedfiles 1
    end
    if not set -q __fish_git_prompt_color_branch
        set -g __fish_git_prompt_color_branch magenta --bold
    end
    if not set -q __fish_git_prompt_showupstream
        set -g __fish_git_prompt_showupstream "informative"
    end
    if not set -q __fish_git_prompt_char_upstream_ahead
        set -g __fish_git_prompt_char_upstream_ahead "↑"
    end
    if not set -q __fish_git_prompt_char_upstream_behind
        set -g __fish_git_prompt_char_upstream_behind "↓"
    end
    if not set -q __fish_git_prompt_char_upstream_prefix
        set -g __fish_git_prompt_char_upstream_prefix ""
    end
    if not set -q __fish_git_prompt_char_stagedstate
        set -g __fish_git_prompt_char_stagedstate "●"
    end
    if not set -q __fish_git_prompt_char_dirtystate
        set -g __fish_git_prompt_char_dirtystate "✚"
    end
    if not set -q __fish_git_prompt_char_untrackedfiles
        set -g __fish_git_prompt_char_untrackedfiles "…"
    end
    if not set -q __fish_git_prompt_char_conflictedstate
        set -g __fish_git_prompt_char_conflictedstate "✖"
    end
    if not set -q __fish_git_prompt_char_cleanstate
        set -g __fish_git_prompt_char_cleanstate "✔"
    end
    if not set -q __fish_git_prompt_color_dirtystate
        set -g __fish_git_prompt_color_dirtystate blue
    end
    if not set -q __fish_git_prompt_color_stagedstate
        set -g __fish_git_prompt_color_stagedstate yellow
    end
    if not set -q __fish_git_prompt_color_invalidstate
        set -g __fish_git_prompt_color_invalidstate red
    end
    if not set -q __fish_git_prompt_color_untrackedfiles
        set -g __fish_git_prompt_color_untrackedfiles $fish_color_normal
    end
    if not set -q __fish_git_prompt_color_cleanstate
        set -g __fish_git_prompt_color_cleanstate green --bold
    end
    if not set -q __fish_prompt_normal
        set -g __fish_prompt_normal (set_color normal)
    end

    # User-specific settings
    set -l color_cwd
    set -l prefix
    set -l suffix
    switch "$USER"
        case root toor
            if set -q fish_color_cwd_root
                set color_cwd $fish_color_cwd_root
            else
                set color_cwd $fish_color_cwd
            end
            set suffix '#'
        case '*'
            set color_cwd $fish_color_cwd
            set suffix '$'
    end

    # Kubernetes context and namespace
    set -l k8s_context ""
    set -l k8s_namespace ""
    if type -q kubectl
        set k8s_context (kubectl config current-context 2>/dev/null)
        if test -n "$k8s_context"
            set k8s_namespace (kubectl config view -o jsonpath="{.contexts[?(@.name==\"$k8s_context\")].context.namespace}" 2>/dev/null)
            if test -z "$k8s_namespace"
                set k8s_namespace "default"
            end
        end
    end

    # Detect active environment from various tools
    set -l env_name ""
    if set -q VIRTUAL_ENV
        # virtualfish or Python venv
        set env_name (basename $VIRTUAL_ENV)
    else if set -q CONDA_DEFAULT_ENV
        # conda
        set env_name $CONDA_DEFAULT_ENV
    end

    # Build the prompt
    # First line: Environment (if active), Time, PWD, Git status, Kubernetes info, and command duration
    if test -n "$env_name"
        set_color green
        echo -n "($env_name) "
        set_color normal
    end

    set_color $color_cwd
    echo -n (date "+%H:%M ")
    echo -n (prompt_pwd)
    set_color normal

    printf '%s ' (__fish_vcs_prompt)

    # Kubernetes info on the same line
    if test -n "$k8s_context"
        set_color purple
        echo -n "[$k8s_context:"
        set_color yellow
        echo -n "$k8s_namespace]"
        set_color normal
        echo -n " "
    end

    # Command duration (if > 500ms) on the same line
    if test $CMD_DURATION -gt 500
        set_color cyan
        echo $CMD_DURATION | awk '{if ($1 > 60000) printf "%.1fm", $1 / 60000; else printf "%.1fs", $1 / 1000}'
        set_color normal
        echo -n " "
    end

    # Newline before the prompt symbol
    echo -e "\n"

    # Second line: Prompt suffix only
    if test $last_status -ne 0
        set_color $fish_color_error
    end
    echo -n "$suffix "

    set_color normal
end
