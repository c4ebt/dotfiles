# robbyrussell, recoloured to match the sketchybar almond-blossom palette
# (~/.config/sketchybar/colors.lua). Overrides the built-in theme of the same
# name, so `omz update` won't touch it. Needs a truecolor terminal (Ghostty).
#   sage  #b4c697  leaves      -> prompt arrow (last command OK)
#   rust  #c5553b  red buds    -> prompt arrow (last command failed), dirty mark
#   sky   #7faab8  sky blue    -> current directory
#   haze  #9db6ba  blue-grey   -> git:( )
#   cream #e4e3b6  blossom     -> branch name

PROMPT="%(?:%B%F{#b4c697}%1{➜%} :%B%F{#c5553b}%1{➜%} )%b%F{#7faab8}%c%f"
PROMPT+=' $(git_prompt_info)'

ZSH_THEME_GIT_PROMPT_PREFIX="%F{#9db6ba}git:(%F{#e4e3b6}"
ZSH_THEME_GIT_PROMPT_SUFFIX="%f "
ZSH_THEME_GIT_PROMPT_DIRTY="%F{#9db6ba}) %F{#c5553b}%1{✗%}"
ZSH_THEME_GIT_PROMPT_CLEAN="%F{#9db6ba})"
