# Lumen shell theme for Zsh — source after powerlevel10k/oh-my-zsh.
# Palette: ink #17251f, cream #fcf9f4, coral #e75b3a, teal #2a9d94 (256-color approximations).
autoload -Uz colors && colors
autoload -Uz vcs_info
zstyle ':vcs_info:git:*' formats ' %F{37}git:%b%f'
zstyle ':vcs_info:git:*' actionformats ' %F{37}git:%b|%a%f'
precmd() { vcs_info }
setopt PROMPT_SUBST

# LS colors matching Lumen (directories teal, executables coral, links green)
export LS_COLORS='di=1;38;5;37:ln=38;5;71:so=38;5;203:pi=38;5;179:ex=1;38;5;203:bd=38;5;179:cd=38;5;179:su=37;41:sg=30;43:tw=30;42:ow=34;42:st=37;44:*.tar=38;5;203:*.tgz=38;5;203:*.zip=38;5;203:*.gz=38;5;203:*.zst=38;5;203:*.png=38;5;37:*.jpg=38;5;37:*.jpeg=38;5;37:*.webp=38;5;37:*.mp4=38;5;37:*.pdf=38;5;203:*.md=38;5;230'

# Lumen prompt: cream path, coral chevron, teal git branch, clock on right
PROMPT=$'\n%F{37}%B❯%b%F{230} %~%F{245}${vcs_info_msg_0_}\n%F{203}❯%f '
RPROMPT='%F{245}%T%f'
