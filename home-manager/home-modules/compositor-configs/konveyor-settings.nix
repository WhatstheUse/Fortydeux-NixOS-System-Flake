# Shared declarative Konveyor settings for all hosts.
{
  hideDesktopWidgets = true;
  fillPanelsOnMaximize = true;

  experiments = {
    preventFullscreenMinimize = true;
  };

  layout = {
    fixedWorkspaceCount = 0;
    horizontalDesktops = false;
    gaps = 5;
    centerFocusedColumn = "on-overflow";
    newColumnPosition = "right";
    alwaysExpandSingleColumn = false;
    presetColumnWidths = [ 0.33 0.5 0.8 1.0 ];
    defaultColumnWidth = { proportion = 0.8; };
    rememberWindowSizes = true;
    rememberWindowPositions = true;
    groupAppWindows = "stack";
    maxRowsPerColumn = 5;
    newWindowPlacement = "column";
    floatChildWindows = false;
    focusRing = {
      width = 2;
      activeColor = "accent";
      activeStyle = "Default-Style";
      inactiveStyle = "Default-Style-Inactive";
      urgentStyle = "Default-Attention-Style";
    };
    border = {
      on = false;
      width = 4;
      activeColor = "accent";
      inactiveColor = "#505050";
      urgentColor = "#9b0000";
    };
    defaultColumnDisplay = "tabbed";
    emptyWorkspaceAboveFirst = true;
    alwaysCenterSingleColumn = true;
    tabIndicator = {
      position = "left";
      width = 8;
      gapsBetweenTabs = 3;
      cornerRadius = 16;
    };
  };

  gestures = {
    hotCorners = {
      enabled = false;
    };
    titlebarDrag = "move-window";
    resizeTiledWindows = true;
    touchpad = {
      enabled = true;
      swipeFingers = 3;
      pinchFingers = 4;
      naturalSwipe = true;
      horizontalSwipe = "scroll-view";
      verticalSwipe = "switch-workspace";
      pinch = "zoom";
      windowSwipeFingers = 4;
      windowHorizontalSwipe = "consume-or-expel";
      windowVerticalSwipe = "move-window";
      threeFingerTap = "cycle-width";
      fourFingerTap = "kontrol-panel";
      fiveFingerTap = "off";
    };
    touchscreen = {
      enabled = true;
      swipeFingers = 3;
      pinchFingers = 4;
      naturalSwipe = true;
      horizontalSwipe = "scroll-view";
      verticalSwipe = "switch-workspace";
      pinch = "zoom"; 
      windowSwipeFingers = 4;
      windowHorizontalSwipe = "consume-or-expel";
      windowVerticalSwipe = "move-window";
      longPressToMove = true;
      longPressMs = 500;
      threeFingerTap = "cycle-width";
      fourFingerTap = "kontrol-panel";
      fiveFingerTap = "off";
    };
  };

  monitorProfiles = {
    portrait = {
      match = {
        aspectRatioBelow = 1.0;
      };
      layout = {
        defaultColumnWidth = { proportion = 1.0; };
        presetColumnWidths = [ 0.5 1.0 ];
        newWindowPlacement = "stack";
        maxRowsPerColumn = 2;
      };
    };
    ultrawide = {
      match = {
        aspectRatioAbove = 2.0;
      };
      layout = {
        presetColumnWidths = [ 0.25 0.5 0.75 1.0 ];
      };
    };
  };

  windowRules = [
    {
      geometryCornerRadius = 4;
      clipToGeometry = true;
    }
    {
      match = [{ appId = "^org\\.wezfurlong\\.wezterm$"; }];
    }
    {
      match = [{ appId = "firefox$"; title = "^Picture-in-Picture$"; }];
      openFloating = true;
    }
    {
      match = [{ appId = "^org\\.kde\\.konsole$"; }];
      groupAppWindows = "stack";
    }
    {
      match = [{ appId = "^steam$"; }];
      floatChildWindows = { args = [ true ]; };
    }
    {
      match = [{ appId = "^steam$"; title = "^Steam$"; }];
      openFloating = false;
    }
    {
      match = [{ appId = "^org\\.kde\\.plasma\\.emojier$"; }];
      openFloating = true;
    }
    {
      match = [{
        appId = "^steam$";
        title = "^(SteamWebhelper|about:blank.*|.+ Menu|.+ Supernav|notificationtoasts_.*|Special Offers)$";
      }];
      manage = false;
    }
  ];

  borderStyles = {
    "Default-Style" = {
      layers = [
        {
          kind = "elastic";
          colors = [ "accent" "#ffffff" ];
          width = 8;
          blend = "add";
          count = 1;
          thickness = 5;
          drives = [{
            setting = "color-mix";
            signal = "scroll.speed";
            amount = 0.5;
            curve = "square";
            smooth = 0.1;
          }];
        }
        {
          kind = "bass-thump";
          colors = [ "accent" ];
          width = 3;
          blend = "add";
          baseline = 0;
        }
        {
          kind = "gradient";
          colors = [ "accent" ];
          speed = 0;
        }
        {
          kind = "glow";
          blend = "add";
          colors = [ "accent" ];
          opacity = 0.7;
          speed = 1;
          width = 18;
        }
        {
          kind = "particles";
          colors = [ "accent" ];
          blend = "add";
          direction = "up";
          width = 20;
        }
        {
          kind = "shimmer";
          colors = [ "#ffffff" "accent" ];
          width = 6;
          blend = "add";
        }
        {
          kind = "waveform";
          colors = [ "#2fffb0" "#2f7bff" ];
          width = 14;
          blend = "add";
        }
        {
          kind = "particles";
          blend = "add";
          count = 129;
          fireOn = [ "audio.beat" ];
          colors = [ "accent" ];
        }
        {
          kind = "ripple";
          colors = [ "accent" ];
          opacity = 0.8;
          blend = "add";
          speed = 1;
          fireOn = [ "focus" ];
        }
        {
          kind = "particles";
          blend = "add";
          colors = [ "#ffffff" "accent" ];
          fireOn = [ "scroll.step" ];
          count = 80;
          rate = 106;
          drives = [{
            setting = "direction";
            signal = "scroll.direction";
            amount = 0.5;
            curve = "linear";
            smooth = 0.1;
          }];
        }
        {
          kind = "particles";
          blend = "add";
          colors = [ "#ffffff" "accent" ];
          fireOn = [ "click" "keypress" ];
          count = 104;
          rate = 176;
        }
      ];
    };
    "Default-Style-Inactive" = {
      layers = [
        {
          kind = "shimmer";
          width = 6;
          blend = "add";
          colors = [ "#141414" "#ffffff" ];
        }
        {
          kind = "bass-thump";
          width = 3;
          blend = "add";
          colors = [ "#ffffff" ];
        }
        {
          kind = "waveform";
          width = 14;
          blend = "add";
          colors = [ "#141414" "#ffffff" ];
        }
        {
          kind = "particles";
          blend = "add";
          count = 129;
          fireOn = [ "audio.beat" ];
          colors = [ "#ffffff" "#141414" ];
        }
      ];
    };
    "Default-Attention-Style" = {
      layers = [
        {
          kind = "gradient";
          angle = 90;
          colors = [ "#ff5a1f" "#ffb347" ];
          speed = 0.5;
        }
        {
          kind = "particles";
          blend = "add";
          colors = [ "#ffd27a" "#ff5a1f" ];
          count = 64;
          direction = "up";
          lifetime = 1.4;
          rate = 40;
          size = 2.5;
          speed = 0.8;
          width = 25;
        }
        {
          kind = "pulse";
          colors = [ "#ff1f1f" "#ff8a1f" ];
          speed = 1.5;
        }
      ];
    };
  };

  binds = [
      { trigger = "Mod+K"; hotkeyOverlayTitle = "Show Shortcut Cheatsheet"; action = { name = "show-hotkey-overlay"; }; }
      { trigger = "Mod+Grave"; hotkeyOverlayTitle = "Toggle Monitor Overlay"; action = { name = "spawn"; args = [ "$HOME/.local/bin/monitor-overlay" "toggle" ]; }; }
      { trigger = "Mod+Return"; action = { name = "spawn"; args = [ "konsole" ]; }; }
      { trigger = "Mod+Q"; action = { name = "close-window"; }; }
      { trigger = "Mod+Left"; action = { name = "focus-column-left"; }; }
      { trigger = "Mod+Down"; action = { name = "focus-window-or-workspace-down"; }; }
      { trigger = "Mod+Up"; action = { name = "focus-window-or-workspace-up"; }; }
      { trigger = "Mod+Right"; action = { name = "focus-column-right"; }; }
      { trigger = "Mod+H"; action = { name = "focus-column-left"; }; }
      { trigger = "Mod+J"; action = { name = "focus-window-or-workspace-down"; }; }
      { trigger = "Mod+Shift+Left"; action = { name = "move-column-left"; }; }
      { trigger = "Mod+Shift+Down"; action = { name = "move-window-down-or-to-workspace-down"; }; }
      { trigger = "Mod+Shift+Up"; action = { name = "move-window-up-or-to-workspace-up"; }; }
      { trigger = "Mod+Shift+Right"; action = { name = "move-column-right"; }; }
      { trigger = "Mod+Shift+H"; action = { name = "move-column-left"; }; }
      { trigger = "Mod+Shift+J"; action = { name = "move-window-down-or-to-workspace-down"; }; }
      { trigger = "Mod+Shift+K"; action = { name = "move-window-up-or-to-workspace-up"; }; }
      { trigger = "Mod+Shift+L"; action = { name = "move-column-right"; }; }
      { trigger = "Mod+Home"; action = { name = "focus-column-first"; }; }
      { trigger = "Mod+End"; action = { name = "focus-column-last"; }; }
      { trigger = "Mod+Ctrl+Home"; action = { name = "move-column-to-first"; }; }
      { trigger = "Mod+Ctrl+End"; action = { name = "move-column-to-last"; }; }
      { trigger = "Mod+Ctrl+Left"; action = { name = "focus-monitor-left"; }; }
      { trigger = "Mod+Ctrl+Down"; action = { name = "focus-workspace-down"; }; }
      { trigger = "Mod+Ctrl+Up"; action = { name = "focus-workspace-up"; }; }
      { trigger = "Mod+Ctrl+Right"; action = { name = "focus-monitor-right"; }; }
      { trigger = "Mod+Ctrl+H"; action = { name = "focus-monitor-left"; }; }
      { trigger = "Mod+Ctrl+J"; action = { name = "focus-monitor-down"; }; }
      { trigger = "Mod+Ctrl+K"; action = { name = "focus-monitor-up"; }; }
      { trigger = "Mod+Ctrl+L"; action = { name = "focus-monitor-right"; }; }
      { trigger = "Mod+Shift+Ctrl+Left"; action = { name = "move-column-to-monitor-left"; }; }
      { trigger = "Mod+Shift+Ctrl+Down"; action = { name = "move-column-to-monitor-down"; }; }
      { trigger = "Mod+Shift+Ctrl+Up"; action = { name = "move-column-to-monitor-up"; }; }
      { trigger = "Mod+Shift+Ctrl+Right"; action = { name = "move-column-to-monitor-right"; }; }
      { trigger = "Mod+Shift+Ctrl+H"; action = { name = "move-column-to-monitor-left"; }; }
      { trigger = "Mod+Shift+Ctrl+J"; action = { name = "move-column-to-monitor-down"; }; }
      { trigger = "Mod+Shift+Ctrl+K"; action = { name = "move-column-to-monitor-up"; }; }
      { trigger = "Mod+Shift+Ctrl+L"; action = { name = "move-column-to-monitor-right"; }; }
      { trigger = "Mod+Page_Down"; action = { name = "focus-workspace-down"; }; }
      { trigger = "Mod+Page_Up"; action = { name = "focus-workspace-up"; }; }
      { trigger = "Mod+Shift+Page_Down"; action = { name = "move-column-to-workspace-down"; }; }
      { trigger = "Mod+Shift+Page_Up"; action = { name = "move-column-to-workspace-up"; }; }
      { trigger = "Mod+Shift+U"; action = { name = "move-column-to-workspace-down"; }; }
      { trigger = "Mod+Shift+I"; action = { name = "move-column-to-workspace-up"; }; }
      { trigger = "Mod+Ctrl+Page_Down"; action = { name = "move-workspace-down"; }; }
      { trigger = "Mod+Ctrl+Page_Up"; action = { name = "move-workspace-up"; }; }
      { trigger = "Mod+Ctrl+U"; action = { name = "move-workspace-down"; }; }
      { trigger = "Mod+Ctrl+I"; action = { name = "move-workspace-up"; }; }
      { trigger = "Mod+WheelScrollDown"; cooldownMs = 150; action = { name = "focus-workspace-down"; }; }
      { trigger = "Mod+WheelScrollUp"; cooldownMs = 150; action = { name = "focus-workspace-up"; }; }
      { trigger = "Mod+Ctrl+Alt+WheelScrollDown"; cooldownMs = 150; action = { name = "move-column-to-workspace-down"; }; }
      { trigger = "Mod+Ctrl+Alt+WheelScrollUp"; cooldownMs = 150; action = { name = "move-column-to-workspace-up"; }; }
      { trigger = "Mod+WheelScrollRight"; action = { name = "focus-column-right"; }; }
      { trigger = "Mod+WheelScrollLeft"; action = { name = "focus-column-left"; }; }
      { trigger = "Mod+Ctrl+WheelScrollRight"; action = { name = "move-column-right"; }; }
      { trigger = "Mod+Ctrl+WheelScrollLeft"; action = { name = "move-column-left"; }; }
      { trigger = "Mod+Shift+WheelScrollDown"; action = { name = "focus-column-right"; }; }
      { trigger = "Mod+Shift+WheelScrollUp"; action = { name = "focus-column-left"; }; }
      { trigger = "Mod+Ctrl+Shift+WheelScrollDown"; action = { name = "move-column-right"; }; }
      { trigger = "Mod+Ctrl+Shift+WheelScrollUp"; action = { name = "move-column-left"; }; }
      { trigger = "Mod+1"; action = { name = "focus-workspace"; args = [ 1 ]; }; }
      { trigger = "Mod+2"; action = { name = "focus-workspace"; args = [ 2 ]; }; }
      { trigger = "Mod+3"; action = { name = "focus-workspace"; args = [ 3 ]; }; }
      { trigger = "Mod+4"; action = { name = "focus-workspace"; args = [ 4 ]; }; }
      { trigger = "Mod+5"; action = { name = "focus-workspace"; args = [ 5 ]; }; }
      { trigger = "Mod+6"; action = { name = "focus-workspace"; args = [ 6 ]; }; }
      { trigger = "Mod+7"; action = { name = "focus-workspace"; args = [ 7 ]; }; }
      { trigger = "Mod+8"; action = { name = "focus-workspace"; args = [ 8 ]; }; }
      { trigger = "Mod+9"; action = { name = "focus-workspace"; args = [ 9 ]; }; }
      { trigger = "Mod+Shift+1"; action = { name = "move-column-to-workspace"; args = [ 1 ]; }; }
      { trigger = "Mod+Shift+2"; action = { name = "move-column-to-workspace"; args = [ 2 ]; }; }
      { trigger = "Mod+Shift+3"; action = { name = "move-column-to-workspace"; args = [ 3 ]; }; }
      { trigger = "Mod+Shift+4"; action = { name = "move-column-to-workspace"; args = [ 4 ]; }; }
      { trigger = "Mod+Shift+5"; action = { name = "move-column-to-workspace"; args = [ 5 ]; }; }
      { trigger = "Mod+Shift+6"; action = { name = "move-column-to-workspace"; args = [ 6 ]; }; }
      { trigger = "Mod+Shift+7"; action = { name = "move-column-to-workspace"; args = [ 7 ]; }; }
      { trigger = "Mod+Shift+8"; action = { name = "move-column-to-workspace"; args = [ 8 ]; }; }
      { trigger = "Mod+Shift+9"; action = { name = "move-column-to-workspace"; args = [ 9 ]; }; }
      { trigger = "Super+Alt+1"; action = { name = "focus-taskbar-item"; args = [ 1 ]; }; }
      { trigger = "Super+Alt+2"; action = { name = "focus-taskbar-item"; args = [ 2 ]; }; }
      { trigger = "Super+Alt+3"; action = { name = "focus-taskbar-item"; args = [ 3 ]; }; }
      { trigger = "Super+Alt+4"; action = { name = "focus-taskbar-item"; args = [ 4 ]; }; }
      { trigger = "Super+Alt+5"; action = { name = "focus-taskbar-item"; args = [ 5 ]; }; }
      { trigger = "Super+Alt+6"; action = { name = "focus-taskbar-item"; args = [ 6 ]; }; }
      { trigger = "Super+Alt+7"; action = { name = "focus-taskbar-item"; args = [ 7 ]; }; }
      { trigger = "Super+Alt+8"; action = { name = "focus-taskbar-item"; args = [ 8 ]; }; }
      { trigger = "Super+Alt+9"; action = { name = "focus-taskbar-item"; args = [ 9 ]; }; }
      { trigger = "Super+Alt+0"; action = { name = "focus-taskbar-item"; args = [ 10 ]; }; }
      { trigger = "Mod+BracketLeft"; action = { name = "consume-or-expel-window-left"; }; }
      { trigger = "Mod+BracketRight"; action = { name = "consume-or-expel-window-right"; }; }
      { trigger = "Mod+Comma"; action = { name = "consume-window-into-column"; }; }
      { trigger = "Mod+Period"; action = { name = "expel-window-from-column"; }; }
      { trigger = "Mod+R"; action = { name = "switch-preset-column-width"; }; }
      { trigger = "Mod+Shift+R"; action = { name = "switch-preset-column-width-back"; }; }
      { trigger = "Mod+Ctrl+Shift+R"; action = { name = "switch-preset-window-height"; }; }
      { trigger = "Mod+Ctrl+R"; action = { name = "reset-window-height"; }; }
      { trigger = "Mod+F"; action = { name = "maximize-column"; }; }
      { trigger = "Mod+Shift+F"; action = { name = "fullscreen-window"; }; }
      { trigger = "Mod+Ctrl+F"; action = { name = "expand-column-to-available-width"; }; }
      { trigger = "Mod+C"; action = { name = "center-column"; }; }
      { trigger = "Mod+Ctrl+C"; action = { name = "center-visible-columns"; }; }
      { trigger = "Mod+Minus"; action = { name = "set-column-width"; args = [ "-10%" ]; }; }
      { trigger = "Mod+Equal"; action = { name = "set-column-width"; args = [ "+10%" ]; }; }
      { trigger = "Mod+Shift+Minus"; action = { name = "set-window-height"; args = [ "-10%" ]; }; }
      { trigger = "Mod+Shift+Equal"; action = { name = "set-window-height"; args = [ "+10%" ]; }; }
      { trigger = "Mod+Space"; action = { name = "toggle-window-floating"; }; }
      { trigger = "Mod+Shift+Space"; action = { name = "switch-focus-between-floating-and-tiling"; }; }
      { trigger = "Mod+Shift+W"; action = { name = "toggle-column-tabbed-display"; }; }
  ];
}
