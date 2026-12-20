# Load completions from the SDK already selected by mise.
if [[ -r "${commands[gcloud]:h:h}/completion.zsh.inc" ]]; then
  source "${commands[gcloud]:h:h}/completion.zsh.inc"
fi
