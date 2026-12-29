# README

**Author:** Fortydeux

## Disclaimer and intention:

This is a work-in-progress personal NixOS Flake featuring multiple desktop environments and Wayland compositors. The system includes KDE Plasma, COSMIC Desktop, and five compositors: Hyprland, Niri, Sway, River, and Wayfire - each with customized configurations that attempt to show off each compositor's strengths without customizing them too drastically.

As such, it is mostly intended for personal use, but made public for the sake of sharing and easy reference. 

Feel free to use my setup or any parts of it that you find useful. 

I am still very much learning Nix along with many other things, so please leave feedback for any bugs, better practices, corrections, or appreciation, as indicated. 

...that being said, please don't expect speedy updates or support, as this is just a personal/hobby endeavor.

It is also possible that I may leave this flake in a slightly broken state while I'm working on things (although generally not for long, as I daily drive it), so try it at your own risk.

![Hyprland Screenshot](https://github.com/WhatstheUse/Fortydeux-NixOS-System-Flake/blob/main/media/fortyflake-hyprland-screenshot.png)

### My intention with all of these Window Managers/Compositors was to make reasonably nice, usable configs, without changing too much, so that I (and others with the magic of Nix Flakes) can experience how these WMs operate close-ish to Vanilla, but with some of the basic QOL additions already in place.

### I have also opted to leave most of the config files in their raw format, and write them to the $HOME/.config/ directory using home-manager's home.files function. This makes it easier for myself and others to view and edit easily without the surrounding .nix syntax, and also makes them easier to share to non-Nix machines.

### **Important Note on Configuration Management:**
Most major compositor configurations (Hyprland, River, Sway, Wayfire, Niri) are now managed as Nix modules in `home-manager/home-modules/compositor-configs/`. The original dotfiles for these have been moved to backup files (labeled with "-backup"). **Editing these backup files will have no effect** - you must edit the Nix modules instead. However, many smaller utilities (dunst, mako, ranger, etc.) are still managed as dotfiles. Check `home-manager/home-modules/dotfiles-controller.nix` to see which configurations are managed as Nix modules vs dotfiles.

### **Hyprland Hyprscroller Plugin:**
My Hyprland configuration uses the Hyprscroller plugin by default, which provides a PaperWM-like scrolling behavior that is **NOT** Hyprland's default tiling behavior. If you prefer traditional Hyprland tiling, you should comment out the Hyprscroller plugin in `hyprland-config.nix` and may want to reassign some keybindings accordingly.

### **Multi-Host Architecture:**
This flake supports five different host configurations, each tailored for specific hardware or use cases. The username is abstracted to a single variable in `flake.nix`, making it easy to deploy across multiple machines while maintaining consistent configurations.

## Host Configurations

This flake includes several host configurations, each tailored for specific hardware or use cases:

- **Blacktetra** (Recommended for new users): General-purpose configuration using the Zen kernel, optimized for reasonably specced hardware
- **Blackfin**: Music production optimized with Musnix, real-time kernel, and Firewire audio interface support
- **Archerfish**: Microsoft Surface Book configuration with surface kernel and GitHub Actions for kernel caching
- **Killifish**: Another Microsoft Surface Book variant with surface kernel support
- **Pufferfish**: Barebones configuration for older, underpowered machines using Xanmod kernel

**For new users, I recommend starting with the Blacktetra configuration** to get the most out of this flake without the complexity of specialized hardware configurations.

## Install

With disclaimers and descriptors out of the way, the build instructions would go something like this:

### First you want to have a fresh install of NixOS, or one that you don't mind messing up

### Then go ahead and follow these instructions:

git clone <this-repo> (I am cloning into a new folder called 'fortyflake,' you can change the folder, but will need to change your following commands to suit):
```
git clone https://github.com/WhatstheUse/Fortydeux-NixOS-System-Flake.git ~/fortyflake
```

then cd into Flake directory and generate your hardware-configuration into <flake-dir>/nixos-config/hosts/blacktetra/ /note: you could also copy this from your '/etc/nixos/hardware-configuration.nix'/ (I am managing multiple machines with this flake, and I suggest building "blacktetra" host for most users, unless you are on very specific hardware: archerfish and killifish hosts are tailored to MS Surface Book devices, blackfin is optimized for music production, and pufferfish is for older underpowered machines).
> **Note:** This step is very important! A wrong hardware config can break your system, although with the beauty of NixOS you should still be fine to roll back by booting into your previous build.

```
cd ~/fortyflake

sudo nixos-generate-config --show-hardware-config > nixos-config/hosts/blacktetra/hardware-configuration.nix
```

**Change your username in flake.nix:**
- The username is now abstracted to a single variable in `flake.nix` (line 33)
- **CRITICAL:** If you change the username, you MUST also set a password for the new user, or you will lock yourself out of your system!
- The username change will automatically propagate to all system and home-manager configurations

**IMPORTANT: Setting a Password After Username Change**

When you change the username in `flake.nix`, you create a new user account without a password. You have **two options** to avoid getting locked out:

**Option 1: Set password after first build (Recommended)**
1. Build the system first with your new username
2. After the build completes, set a password for your new user:
   ```bash
   sudo passwd your-new-username
   ```
3. Then build home-manager configuration

**Note: If your-new-username in `flake.nix` is the same as your current username that you set while installing NixOS, you should be fine, since the user already exists on your system - The issue comes from trying to log in to a user account that doesn't have a password already set, but now appears as the only user on the system**

**Option 2: Set password in configuration (Advanced)**
If you want to set the password in the configuration itself, you can add a `hashedPassword` to the user configuration in `nixos-config/system-modules/common-config.nix`:

```nix
users.users.${username} = {
  shell = pkgs.fish;
  isNormalUser = true;
  description = "${builtins.substring 0 1 (lib.toUpper username)}${builtins.substring 1 (builtins.stringLength username) username}";
  # Generate a hashed password with: mkpasswd -m sha-512
  hashedPassword = "$6$your-hashed-password-here";
  extraGroups = [ "networkmanager" "wheel" "video" "audio" "jackaudio" "lp" "surface-control" "uinput" ];
  packages = [ ];
};
```

To generate a hashed password, run: `mkpasswd -m sha-512` and copy the output.

**⚠️ WARNING:** If you don't set a password and try to log in, you will be locked out of your system and will need to boot into emergency mode or your previous build generation to fix it!

*** Once these steps are done, you are ready to build the flake

- First build the system with "nixos-rebuild" and "--flake" option: 

```
cd ~/fortyflake

sudo nixos-rebuild switch --flake .#blacktetra-nixos
```
- Then install home-manager and build the home-manager configuration with the following command:
```
nix run home-manager/master -- switch --flake .#your-new-username@blacktetra-nixos
```

Assuming everything now builds correctly, you should have a very decent system running KDE Plasma Wayland Desktop and COSMIC DE, plus my customized compositor setups with Hyprland, River, Sway, Wayfire, and Niri.

I now daily drive Niri, Sway, and Hyprland equally, so Hyprland is no longer the sole focus. My configurations have become more opinionated as I've tightened up keybindings for consistency across compositors, though due to their different workflows and capabilities, users cannot expect full consistency.

**For new users, I recommend trying Niri first**, as *it provides a heads-up display of important keybindings* when launched, including a keybinding to reference this list at any time. *This is a great way to become accustomed to the keybindings that produce relatively consistent behavior across my compositor configurations*.

For all compositors, you'll find the configurations within `home-manager/home-modules/compositor-configs/`. Check the respective config files to see full keybinding lists and customize your setup.

### USB scratch space for Nix builds

The shared NixOS and Home Manager configurations install `rebuild-wizard` on PATH. Run it from the flake checkout to see the current scratch status and free space, choose NixOS or Home Manager, then choose the internal disk or an external USB drive for temporary build files. For NixOS, **Switch** activates the new generation now and sets it as the boot default. **Boot** sets it as the default for your next reboot. Home Manager uses `switch`. The wizard offers the current checkout and hostname as rebuild defaults and lets you change them.

```bash
rebuild-wizard
```

Use ext4, Btrfs, XFS, or F2FS on a USB drive. The picker displays the detected filesystem and reports unsupported formats such as exFAT and FAT32. The tool mounts the selected partition at `/mnt/nix-scratch` and creates a `build` directory as needed. The drive can hold other files. Its filesystem root and the scratch directory need to be root-owned and writable only by root. If the desktop already mounted the partition, unmount it in the file manager first.

One setup serves any local build using the systemd-managed Nix daemon. Cache downloads and finished outputs still use `/nix/store`. The wizard reuses an active USB scratch drive or prompts for one. Choosing the internal disk disables a scratch drive managed by this tool before rebuilding.

After a USB-backed rebuild, the wizard asks whether to unmount the drive or leave scratch enabled. It disables scratch and unmounts the drive after 30 minutes without a choice. The wizard authorizes cleanup with sudo before rebuilding, so the prompt can outlast sudo's credential cache. Both enabling and disabling scratch restart the daemon. If another Nix job is active or the drive is busy, cleanup reports the problem so you can retry before unplugging. The daemon override is temporary and disappears on reboot.

```bash
rebuild-wizard list
rebuild-wizard enable /dev/sda1
rebuild-wizard status
rebuild-wizard disable
```

### Cross-Compositor Keybindings (Mostly Consistent):

**Application Launchers:**
- **CTRL+SPACE**: Fuzzel app launcher
- **ALT+SPACE**: Anyrun launcher

**Terminal & System:**
- **SUPER+S**: Launch terminal
- **SUPER+Q**: Close window
- **SUPER+SHIFT+E**: Exit compositor

**Window Management:**
- **SUPER+F**: Toggle maximize 
- **SUPER+SHIFT+F**: Toggle fullscreen 
- **SUPER+RETURN**: Toggle float 

**Navigation (Arrow Keys):**
- **SUPER+Arrow Keys**: Change focus for windows/columns
- **SUPER+SHIFT+Arrow Keys**: Move windows/columns within workspace
- **SUPER+CRTL+Arrow keys**: Move windows/columns to other workspace

**Workspace/Column Management:**
- **SUPER+1-9**: Switch to numbered workspace
- **SUPER+SHIFT+1-9**: Move window to workspace/column
- **SUPER+CTRL+Left/Right/Up/Down**: Switch workspaces

**Special Features:**
- **SUPER+SHIFT+Slash**: Show keybinds overlay (Niri)
- **SUPER/ALT+Tab**: Application switching
- **SUPER+Grave**: Overview (Niri, Hyprscroller)

**Voice Dictation (Available in most compositors):**
- **SUPER+X**: Faster-Whisper dictation (momentary)
- **SUPER+SHIFT+X**: WhisperCPP dictation (momentary)
- **SUPER+Backslash**: Faster-Whisper dictation (toggle)
- **SUPER+SHIFT+Backslash**: WhisperCPP dictation (toggle)

### Notes on Compositor Differences:
- **Hyprland**: Flashy and fast tiling compositor - I'm using Hyprscroller plugin for PaperWM-like behavior (see note above)
- **River**: Uses a tag system instead of standard workspaces
- **Niri**: Column-based layout similar to PaperWM
- **Sway**: Traditional i3-style tiling with workspaces
- **Wayfire**: More traditional floating window management, but with some fun Compiz-style tricks up its sleave

Each compositor has its own unique features and capabilities. Check the respective config files in `home-manager/home-modules/compositor-configs/` for complete keybinding lists and customization options.

### Important note about configuration editing within this Flake:
- Most major compositor configurations are now managed as Nix modules in `home-manager/home-modules/compositor-configs/`
- To edit these configurations, you need to modify the Nix files within the flake, then run "home-manager switch" to write the updated files to $HOME
- You may even need to reboot or SUPER+SHIFT+E to quit and log back in to see your changes
- This is a MUCH more cumbersome workflow, especially for compositors that support hot-reloads where normally saving the config file would trigger an automatic reload of the config, giving immediate feedback of changes - when doing heavy modifications, it may make sense to comment out the config module or home.file write lines, and edit the configs directly in $HOME/.config while making your heavy changes, then move back to home.file write or Nix config module when more stable
- Therefore, if you are making a lot of changes, you may want to stop Home-manager from managing these files (comment out and run switch command), and go back to editing them directly within your $HOME directory until most of your edits are done, at which time you may choose to copy them back into the appropriate Nix modules and resume home-manager's management of them
- Smaller utilities (dunst, mako, ranger, etc.) are still managed as dotfiles in `home-manager/home-modules/dotfiles/` - check `dotfiles-controller.nix` to see which configurations are managed as Nix modules vs dotfiles

### Theming notes
- Most theming is applied via Stylix, and can be managed via the system and home-manager theming modules, `nixos-modules/system-theme.nix` and `home-modules/theming.nix`, respectively.

Please contact me with any questions/comments. Thanks! 

Also many **thanks** to all those I've learned from and whose projects I am using as full packages, or just bits of code from which I've learned or borrowed.

You all have contributed to my learning journey, and building the most fun and productive desktop/wm environment (for my own needs and preferences) in which I've ever had the pleasure to work.

A totally non-comprehensive list:
- The NixOS team
- The creators, developers, maintainers and contributors to all of the amazing projects that I've incorporated, from desktop environments and compositors down to notification widgets, archiving tools and socket connectors. 
- All the Linux Unplugged/Jupiter Broadcasting guys (and community), who got me started on both NixOS and Hyprland - both decisions I've questioned at times, but ultimately find myself better off
- LibrePhoenix - for some of the best NixOS tutorials for a someone like me... as a nurse by trade rather than a developer, I needed a different approach
- ChatGPT - ...um, yeah. It turns out as a nurse, you don't find many friends who are into Linux, Nix, and Hyprland... so having 'someone' to bug with questions repeatedly at all hours, short of a real-world mentor, is pretty invaluable.
- Too many others to mention from github, matrix, etc, from whom I've learned some valuable Nix and configuration tips and tricks. 
