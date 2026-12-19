{ config, pkgs, inputs, lib, ... }:

let
  cfg = config.sessionProfiles.scroll;

  # scroll-git (dawsers/scroll master) built locally instead of via
  # scroll-flake's package: current master scrollmsg requires readline,
  # which scroll-flake's overlay does not add yet. The rest mirrors
  # scroll-flake's overlays/scroll-git.nix.
  scrollUnwrapped = pkgs.sway-unwrapped.overrideAttrs (old: {
    src = inputs.scroll-flake.inputs.scroll-git;
    meta.mainProgram = "scroll";
    patches = [ ];

    nativeBuildInputs = old.nativeBuildInputs ++ (with pkgs; [
      glslang
      lcms
      hwdata
      libliftoff
    ]);

    buildInputs = old.buildInputs ++ (with pkgs; [
      lua54Packages.lua
      vulkan-loader
      xwayland
      seatd
      lcms
      libdisplay-info
      libxcb-render-util
      libxcb-errors
      libliftoff
      libgbm
      readline
    ]);
  });
  scrollGit = pkgs.sway.override { sway-unwrapped = scrollUnwrapped; };
in
{
  imports = [
    inputs.scroll-flake.nixosModules.default
  ];

  config = lib.mkIf cfg.enable {
    programs.scroll = {
      enable = true;
      package = scrollGit;
      wrapperFeatures = {
        base = true;
        gtk = true;
      };
      extraSessionCommands = ''
        export SDL_VIDEODRIVER=wayland
        export QT_QPA_PLATFORM=wayland
        export QT_WAYLAND_DISABLE_WINDOWDECORATION="1"
        export _JAVA_AWT_WM_NONREPARENTING=1
        export MOZ_ENABLE_WAYLAND=1
        export XDG_DATA_DIRS="${pkgs.adwaita-icon-theme}/share:${pkgs.kdePackages.breeze-icons}/share:${pkgs.hicolor-icon-theme}/share:$XDG_DATA_DIRS"
      '';
    };
  };
}
