set --local AUTOJUMP_PATH /opt/homebrew/share/autojump/autojump.fish 
if test -e $AUTOJUMP_PATH
    source $AUTOJUMP_PATH
end

eval "$(/opt/homebrew/bin/brew shellenv)"

# Set up fzf key bindings
fzf --fish | source

# uv
fish_add_path "/Users/marcos/.local/bin"
