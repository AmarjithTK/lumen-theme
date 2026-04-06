# Lumen powerline-style prompt for Fish (optional: copy to ~/.config/fish/functions/fish_prompt.fish)
function fish_prompt
    set -l last_status $status
    set -l cwd (prompt_pwd)
    set -l branch ""
    if command -q git
        set branch (git branch --show-current 2>/dev/null)
    end
    set_color 2a9d94
    echo -n "❯ "
    set_color fcf9f4
    echo -n "$cwd"
    if test -n "$branch"
        set_color 5b6a63
        echo -n " git:"
        set_color 5cc8ad
        echo -n "$branch"
    end
    echo
    if test $last_status -eq 0
        set_color e75b3a
    else
        set_color ff8b69
    end
    echo -n "❯ "
    set_color normal
end
