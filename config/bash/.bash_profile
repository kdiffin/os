# Minimal Void bash login profile

# Load interactive bash settings
[[ -f "$HOME/.bashrc" ]] && source "$HOME/.bashrc"

# Ensure user local bin is in PATH
[[ ":$PATH:" != *":$HOME/.local/bin:"* ]] && export PATH="$HOME/.local/bin:$PATH"
