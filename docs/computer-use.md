# Computer Use Setup (Void Linux + Sway)

Two complementary MCP setups for agent computer use without repeated permission prompts.

## 1. Browser Control (`chromium-devtools`)

Modern Chromium (136+) blocks silent remote debugging on the default profile (`~/.config/chromium`) and prompts **Allow** on every fresh WebSocket connection.

- **Launcher:** `~/.local/bin/chromium-agent`
  ```sh
  chromium --remote-debugging-port=9222 --user-data-dir="$HOME/.config/chromium-agent"
  ```
  Sign into your regular sites once in this profile; logins persist with zero prompts.
- **MCP config:** `~/.gemini/antigravity-cli/mcp_config.json`
  ```json
  {
    "mcpServers": {
      "chromium-devtools": {
        "command": "npx",
        "args": [
          "-y",
          "chrome-devtools-mcp@latest",
          "--browserUrl",
          "http://127.0.0.1:9222"
        ]
      }
    }
  }
  ```

## 2. Desktop Control (`@agent-sh/computer-use-linux`)

Install without root:

```sh
npm install -g --prefix ~/.local @agent-sh/computer-use-linux
computer-use-linux doctor
```

### Status on Sway (Wayland)

- **Working out of the box:**
  - Window listing & focusing (`i3`, `wlr-foreign-toplevel`)
  - Screencast & screenshot portal (`xdg-desktop-portal`)
  - Background input seat (`sway-transient-seat`, requires Sway 1.10+; note GTK/Chromium/Xwayland windows don't bind a seat added after startup)
- **Blockers to enable full input + UI trees:**
  1. **Keyboard input:** install `wtype` (or `ydotool` + `ydotoold` for full pointer + keyboard):
     ```sh
     sudo xbps-install -S wtype
     ```
  2. **AT-SPI accessibility tree:** enable `toolkit-accessibility` (or run `setup_accessibility`):
     ```sh
     gsettings set org.gnome.desktop.interface toolkit-accessibility true
     ```
