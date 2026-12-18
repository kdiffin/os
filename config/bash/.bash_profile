# Minimal Void bash login profile

# Load interactive bash settings
[[ -f "$HOME/.bashrc" ]] && source "$HOME/.bashrc"

# Ensure user local and repo bin directories are in PATH
[[ ":$PATH:" != *":$HOME/.local/bin:"* ]] && export PATH="$HOME/.local/bin:$PATH"
[[ -d "$HOME/os/bin" && ":$PATH:" != *":$HOME/os/bin:"* ]] && export PATH="$HOME/os/bin:$PATH"
