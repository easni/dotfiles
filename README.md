# dotfiles

My personal dotfiles for Arch Linux and macOS. I try to keep window management, keybindings, and my terminal setup consistent across both machines.

## Arch Linux

### [Hyprland](hypr/.config/hypr)

I use Hyprland with the dwindle layout, Vim-style keybindings, and numbered workspaces. My [Lua config](hypr/.config/hypr/hyprland.lua) also covers window rules, animations, trackpad gestures, and shortcuts for Quickshell.

### [Quickshell](quickshell/.config/quickshell)

I used [Luci](https://github.com/ElhamSadiqi/Luci), a Dynamic Island-style panel for Hyprland, as a base and heavily modified it for my setup.

- Independent panels on each monitor, with keyboard shortcuts that follow the focused display
- An app launcher, searchable clipboard history, and a calendar
- Bluetooth device management, audio routing, and per-monitor brightness controls
- Drag-and-drop AirDrop support through Omdrop

## macOS

### [AeroSpace](aerospace/.config/aerospace/aerospace.toml)

I configured AeroSpace to match my Hyprland tiling workflow. On either machine, I hold `Caps Lock` and use `h`, `j`, `k`, and `l` to focus windows or the number keys to switch workspaces.

### [SketchyBar](sketchybar/.config/sketchybar)

I use SketchyBar in place of the default macOS menu bar. It shows my first six AeroSpace workspaces, the apps open on each, and the currently focused app. [A shell script](sketchybar/.config/sketchybar/plugins/icon_refresh.sh) updates the icons as windows open, close, or move between workspaces.

## Shared configs

I use the same opinionated editor and terminal setup on both machines.

- My [Neovim config](nvim/.config/nvim/init.lua) is based on [kickstart.nvim](https://github.com/nvim-lua/kickstart.nvim), with [plugins](nvim/.config/nvim/lua/custom/plugins) for Markdown, LaTeX, and Typst, plus my own [zen mode](nvim/.config/nvim/lua/custom/plugins/zen.lua).
- [tmux](tmux/.config/tmux/tmux.conf) shares pane navigation with Neovim and uses a [session picker](scripts/.config/scripts/tmux-sessionizer.sh) to switch between projects.

Both machines also share my configs for [Ghostty](ghostty/.config/ghostty), [Zsh](zsh/.zshrc), [Git](git/.gitconfig), [Yazi](yazi/.config/yazi), and [Zathura](zathura/.config/zathura).
