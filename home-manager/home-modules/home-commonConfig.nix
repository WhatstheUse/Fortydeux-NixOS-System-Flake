{ config, pkgs, username, inputs, lib, ... }:

{
  imports = [
    ./mime-config.nix
    ./screenshot-tools.nix
    ./ai-tools.nix
    inputs.nixvim.homeModules.nixvim
    # inputs.sops-nix.homeManagerModules.sops
  ];

  # Home Manager needs a bit of information about you and the paths it should
  # manage.
  home.username = username;
  home.homeDirectory = "/home/${username}";

  # This value determines the Home Manager release that your configuration is
  # compatible with. This helps avoid breakage when a new Home Manager release
  # introduces backwards incompatible changes.
  #
  # You should not change this value, even if you update Home Manager. If you do
  # want to update the value, then make sure to first check the Home Manager
  # release notes.
  home.stateVersion = "23.11"; # Please read the comment before changing.

  home.backupFileExtension = "backup";
  home.overwriteBackup = true;

  # The home.packages option allows you to install Nix packages into your
  # environment.
  nixpkgs.config.allowUnfree = true;
  
  # Override packages to fix CMake compatibility issues
  # nixpkgs.overlays = [
  #   (final: prev: {
  #     ctranslate2 = prev.ctranslate2.overrideAttrs (oldAttrs: {
  #       nativeBuildInputs = (oldAttrs.nativeBuildInputs or []) ++ [ final.cmake ];
  #       cmakeFlags = (oldAttrs.cmakeFlags or []) ++ [ "-DCMAKE_POLICY_VERSION_MINIMUM=3.5" ];
  #     });
  #   })
  # ];

  home.packages =
    let
      signalDesktopWithKwallet =
        pkgs.symlinkJoin {
          name = "signal-desktop";
          paths = [ pkgs.signal-desktop ];
          buildInputs = [ pkgs.makeWrapper ];
          postBuild = ''
            wrapProgram $out/bin/signal-desktop \
              --add-flags "--password-store=kwallet6"
          '';
        };

      # JACK clients on PipeWire: services.pipewire.jack.enable is
      # deprecated (global LD_LIBRARY_PATH), so PipeWire's JACK libraries
      # (pkgs.pipewire.jack, which also provides the `pw-jack` wrapper)
      # are applied per-application instead.
      #
      # REAPER (src: pkgs/reaper/package.nix): its `jackLibrary` option
      # defaults to libjack2; substituting pipewire.jack puts PipeWire's
      # libjack.so on REAPER's library path in place of jack2's.
      reaperWithPipewireJack =
        pkgs.reaper.override { jackLibrary = pkgs.pipewire.jack; };

      # Patchance has no such option and hardcodes libjack2, so wrap it:
      # prefixing LD_LIBRARY_PATH with pipewire.jack makes its libjack
      # load PipeWire's emulation. Equivalent to `pw-jack patchance`.
      patchanceWithPipewireJack =
        pkgs.symlinkJoin {
          name = "patchance-pw-jack";
          paths = [ pkgs.patchance ];
          buildInputs = [ pkgs.makeWrapper ];
          postBuild = ''
            for bin in $out/bin/*; do
              wrapProgram "$bin" \
                --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath [ pkgs.pipewire.jack ]}"
            done
          '';
        };
    in (with pkgs; [
    # XDG Desktop Portal backends - Required for file choosers and other portal features
    xdg-desktop-portal-gtk
    xdg-desktop-portal-gnome
    gnome-keyring

    # # Adds the 'hello' command to your environment. It prints a friendly
    # # "Hello, world!" when run.
    # hello
    # apostrophe # Distraction-free Markdown editor for GNU/Linux
    # anytype #P2P note-taking tool
    cachix #Command-line client for Nix binary cache hosting https://cachix.org
    castero # TUI Podcast client for the terminal
    # cheese # Cheesy camera app
    ctune # Ncurses internet radio TUI
    # decent-sampler #An audio sample player
    # discord #Discord social client
    ext4magic #Recover / undelete files from ext3 or ext4 partitions
    extundelete #Utility that can recover deleted files from an ext3 or ext4 partition
    fish #Fish terminal
    # freetube #An Open Source YouTube app for privacy
    # fuzzel # Wayland launcher
    gh #Github CLI tool 
    ghostscript #PDF Tools
    ghostty #Fast, native, feature-rich terminal emulator pushing modern features
    kdePackages.ghostwriter # Text editor for Markdown
    # helix #Post modern modal text editor
    img2pdf #Image JPEG to PDF converter with stitching capability
    imagemagick # Software suite to convert, edit, merge, create bitmap images
    # img2pdf # Convert images to PDFs via direct JPEG inclusion
    impala #TUI for managing Wifi
    jellyfin-tui #TUI for Jellyfin music
    # joplin-desktop #An open source note taking and to-do application with synchronisation capabilities - TEMPORARILY DISABLED: uses EOL electron-36.9.5
    # joshuto #Ranger-like TUI file manager written in Rust
    # (kdePackages.kdenlive.overrideAttrs (prevAttrs: {
    #   nativeBuildInputs = (prevAttrs.nativeBuildInputs or [ ]) ++ [ makeBinaryWrapper ];
    #   postInstall = (prevAttrs.postInstall or "") + ''
    #     wrapProgram $out/bin/kdenlive --prefix LADSPA_PATH : ${rnnoise-plugin}/lib/ladspa
    #   '';
    # }))
    # kdePackages.kdenlive # Open source video editor based on MLT and KDE frameworks
 #   logseq #Logseq electron desktop client
    # libinput # Handles input devices in Wayland compositors
    # lan-mouse #Wayland software KVM switch
    lf # Terminal file manager written in Go and heavily inspired by ranger
    # media-downloader #Media-downloader desktop client
    # mediawriter #USB imaage writer
    # moc # Terminal music player
    # musescore #Music notation and composition software
    nix-melt # A ranger-like flake.lock viewer
    nix-search-cli # CLI for searching packages on search.nixos.org
    # nix-search-tv # Fuzzy search for Nix packages - switched to programs enable
    nvchecker # New version checker for software
    # obs-studio #Screen recorder       
    pandoc # Conversion between document formats
    # patchance # replaced by patchanceWithPipewireJack below (PipeWire JACK)
    pdfarranger # GTK4 GUI for arranging, merging, and working with PDF documents
    pdfgrep # Commandline utility to search text in PDF files
    pdfchain # GUI for using pdftk - requires pdftk
    pdftk # Command line tool for working with PDFs
    poppler-utils # Poppler is a PDF rendering library based on the xpdf-3.0 code base. In addition it provides a number of tools that can be installed separately.    
    python3 # Python 3
    pyradio # Curses based internet radio
    radio-cli # Simple radio CLI written in rust
    readest # Modern, feature-rich eBook reader
    # reaper # replaced by reaperWithPipewireJack below (PipeWire JACK)
    retext # Editor for Markdown and reStructuredText
    satty # Modern Screenshot Annotation tool
    # shotcut #Open-source cross-platform video editor
    # signal-desktop # replaced by wrapped version below (adds --password-store=kwallet6)
    # simplex-chat-desktop # SimpleX Chat Desktop Client
    spotify-player # Spotify music client
    ncspot # Spotify music client
    # spotify # Spotify music client - Requires non-free packages enabled
    # super-productivity # To Do List / Time Tracker with Jira Integration
 #   teams #Microsoft Teams application - not yet available for Linux
    # telegram-desktop #Telegram desktop client
    testdisk # Data recovery utilities
    ticktick # A powerful to-do & task management app with seamless cloud synchronization across all your devices
    tealdeer # Simplified and community-driven man pages - Very fast implementation of tldr in Rust
    tmux # Terminal multiplexer
    topgrade # Upgrade all the things
    # vault-tasks # TUI Markdown Task manager
    vlc # Cross-platform media player
    vscode # Open source source code editor developed by Microsoft for Windows, Linux and macOS    
    # kdePackages.yakuake #Drop-down terminal emulator based on Konsole technologies
    # waynergy #A synergy client for Wayland compositors
    wiki-tui # Wikipedia TUI interface
    yt-dlp # Command-line tool to download videos from YouTube.com and other sites (youtube-dl fork)
    # zoom-us # zoom.us video conferencing application
    
    # Alternative audio control applications that work properly
    pwvucontrol  # Modern PipeWire volume control (should have working icons)
    pavucontrol  # Keep original as fallback
    
    # File utilities
    file  # File type detection utility
    
    # PDF tools
    # xournalpp  # Handwriting note-taking application
    evince  # Document viewer for PDF files
    
    # C compiler for treesitter and other tools
    gcc  # GNU Compiler Collection
    
    # Secrets management
    # sops  # Secrets OPerationS - encrypted secrets management

    # Network Tools
    rustscan #Nmap scanner written in Rust
    speedtest-rs # Network speedtest tool written in Rust
    zenmap # Official NMAP security scanner GUI
    
    
  ]) ++ [
    signalDesktopWithKwallet
    reaperWithPipewireJack
    patchanceWithPipewireJack
    (pkgs.callPackage ../../scripts/rebuild-wizard.nix {})
  ];
    # # It is sometimes useful to fine-tune packages, for example, by applying
    # # overrides. You can do that directly here, just don't forget the
    # # parentheses. Maybe you want to install Nerd Fonts with a limited number of
    # # fonts?
    # (pkgs.nerdfonts.override { fonts = [ "FantasqueSansMono" ]; })

    # # You can also create simple shell scripts directly inside your
    # # configuration. For example, this adds a command 'my-hello' to your
    # # environment:
    # (pkgs.writeShellScriptBin "my-hello" ''
    #   echo "Hello, ${config.home.username}!"
    # '')
     
  programs = {
    emacs = {
      enable = true;
      extraPackages = epkgs: with epkgs; [
        # Org-mode and visual enhancements
        org
        org-bullets
        org-modern
        org-appear

        # Productivity and time management
        org-pomodoro
        org-download

        # UI and usability
        which-key
        evil  # Vim keybindings (optional, can remove if not needed)
        evil-org

        # Syntax highlighting and completion
        company

        # Theme (optional)
        doom-themes
      ];

      extraConfig = ''
        ;;; Emacs Org-mode Configuration (Moderate Setup)

        ;; Basic Emacs settings
        (setq inhibit-startup-message t)
        (tool-bar-mode -1)
        (menu-bar-mode -1)
        (scroll-bar-mode -1)
        (global-display-line-numbers-mode 1)
        (setq display-line-numbers-type 'relative)

        ;; Font size
        (set-face-attribute 'default nil :height 120)

        ;; Theme
        (load-theme 'doom-one t)

        ;; Which-key for keybinding discovery
        (require 'which-key)
        (which-key-mode 1)
        (setq which-key-idle-delay 0.5)

        ;; Company mode for completion
        (require 'company)
        (add-hook 'after-init-hook 'global-company-mode)

        ;; Evil mode (Vim keybindings) - comment out if you prefer Emacs bindings
        (require 'evil)
        (evil-mode 1)
        (require 'evil-org)
        (add-hook 'org-mode-hook 'evil-org-mode)
        (evil-org-set-key-theme '(navigation insert textobjects additional calendar))

        ;;; Org-mode Configuration
        (require 'org)

        ;; Org directory structure
        (setq org-directory "~/Documents/Org-Mode/")
        (setq org-default-notes-file (concat org-directory "inbox.org"))

        ;; Org agenda files
        (setq org-agenda-files
              (list (concat org-directory "todo.org")
                    (concat org-directory "notes.org")
                    (concat org-directory "class-notes.org")))

        ;; Visual improvements
        (require 'org-bullets)
        (add-hook 'org-mode-hook (lambda () (org-bullets-mode 1)))

        (require 'org-modern)
        (add-hook 'org-mode-hook 'org-modern-mode)
        (add-hook 'org-agenda-finalize-hook 'org-modern-agenda)

        (require 'org-appear)
        (add-hook 'org-mode-hook 'org-appear-mode)
        (setq org-appear-autolinks t)
        (setq org-appear-autosubmarkers t)
        (setq org-appear-autoentities t)

        ;; Better org-mode display
        (setq org-hide-emphasis-markers t)
        (setq org-pretty-entities t)
        (setq org-startup-indented t)
        (setq org-ellipsis " ▾")

        ;; Org TODO keywords
        (setq org-todo-keywords
              '((sequence "TODO(t)" "IN-PROGRESS(i)" "WAITING(w)" "|" "DONE(d)" "CANCELLED(c)")))

        ;; Org TODO keyword faces
        (setq org-todo-keyword-faces
              '(("TODO" . org-warning)
                ("IN-PROGRESS" . "yellow")
                ("WAITING" . "orange")
                ("DONE" . org-done)
                ("CANCELLED" . "grey")))

        ;; Org capture templates
        (setq org-capture-templates
              '(("t" "Task" entry (file+headline org-default-notes-file "Tasks")
                 "* TODO %?\n  %i\n  %a\n  %T")
                ("n" "Note" entry (file+headline org-default-notes-file "Notes")
                 "* %?\n  %i\n  %a\n  %T")
                ("j" "Journal" entry (file+datetree (concat org-directory "journal.org"))
                 "* %?\nEntered on %U\n  %i")
                ("m" "Meeting" entry (file+headline org-default-notes-file "Meetings")
                 "* MEETING %? :meeting:\n  %T\n  %i")))

        ;; Org refile targets
        (setq org-refile-targets
              '((org-agenda-files :maxlevel . 3)))
        (setq org-refile-use-outline-path 'file)
        (setq org-outline-path-complete-in-steps nil)

        ;; Org babel - code execution support
        (org-babel-do-load-languages
         'org-babel-load-languages
         '((emacs-lisp . t)
           (shell . t)
           (python . t)
           (js . t)))
        (setq org-confirm-babel-evaluate nil)  ; Don't prompt for confirmation
        (setq org-src-fontify-natively t)      ; Syntax highlighting in source blocks
        (setq org-src-tab-acts-natively t)     ; Tab acts as in native mode

        ;; Org-download for images
        (require 'org-download)
        (add-hook 'dired-mode-hook 'org-download-enable)
        (setq-default org-download-image-dir (concat org-directory "images/"))

        ;; Org-pomodoro
        (require 'org-pomodoro)
        (setq org-pomodoro-length 25)
        (setq org-pomodoro-short-break-length 5)
        (setq org-pomodoro-long-break-length 15)

        ;; Key bindings
        (global-set-key (kbd "C-c l") 'org-store-link)
        (global-set-key (kbd "C-c a") 'org-agenda)
        (global-set-key (kbd "C-c c") 'org-capture)
        (global-set-key (kbd "C-c b") 'org-switchb)

        ;; Additional org-mode hooks
        (add-hook 'org-mode-hook 'visual-line-mode)
        (add-hook 'org-mode-hook 'org-indent-mode)

        ;;; End of Org-mode Configuration
      '';
    };
    fzf.enable = true;
    fuzzel = {
      enable = true;
    };
    ghostty = {
      enable = true;
      settings = {
        theme = "stylix";
      };
    };
    helix = {
      enable = true;
      defaultEditor = true;
      settings = {
        # theme = "tokyonight";
        editor = {
          line-number = "relative";
          mouse = true;
        };      
        editor.lsp = {
          display-messages = true;
        };        
        editor.cursor-shape = {
          insert = "bar";
          normal = "block";
          select = "underline";
        };        
        editor.soft-wrap = {
          enable = true;
        };
      };
      languages = {
        language-server = {
          nixd = {
            command = "nixd";
          };
          nil = {
            command = "nil";
          };
        };
        language = [{
          name = "nix";
          language-servers = [ "nixd" "nil" ];
          formatter = {
            command = "nixfmt";
            args = [ "-" ];
          };
          auto-format = false;
        }];       
      };
    };
    nix-search-tv = {
      enable = true;
      enableTelevisionIntegration = true;
    };
    nixvim = {
      enable = true;
      # Pin nixvim to our flake's nixpkgs (matches inputs.nixvim.inputs.nixpkgs.follows).
      # Explicitly setting source raises it above the default priority, which silences
      # nixvim's "default value affected by follows" warning.
      nixpkgs.source = inputs.nixpkgs;
      # enableMan = false;
      # defaultEditor = true;
      waylandSupport = true;
      # Tree-sitter dependencies for :TSInstallFromGrammar
      extraPackages = with pkgs; [
        tree-sitter  # Tree-sitter parser generator
        nodejs      # Node.js for tree-sitter grammar compilation
      ];
      opts = {
        # Tab and indentation settings
        tabstop = 2;
        shiftwidth = 2;
        expandtab = true;
        smartindent = true;
        autoindent = true;
        # Line numbers
        number = true;
        relativenumber = true;
        # Other useful settings
        wrap = true;
        cursorline = true;
        # Allow cursor to wrap to next/previous line with arrow keys
        whichwrap = "b,s,<,>,[,]";
        # Enable system clipboard integration
        clipboard = "unnamedplus";
        # Timeout settings for better plugin compatibility
        timeoutlen = 1000;
        updatetime = 300;
      };
      plugins = {
        avante = {
          enable = true;
          settings = {
            provider = "openrouter";
            auto_suggestions_provider = "openrouter";
            providers = {
              copilot = {
                __raw = ''
                  {
                    parse_curl_args = function() return {} end,
                    parse_response_data = function() return "" end,
                    list_models = function() return {} end,
                  }
                '';
              };
              openrouter = {
                __inherited_from = "openai";
                api_key_name = "OPENROUTER_API_KEY";
                endpoint = "https://openrouter.ai/api/v1";
                model = "anthropic/claude-sonnet-4.5";
                timeout = 30000;
                model_names = [
                  # Anthropic Claude 
                  "anthropic/claude-sonnet-4.5"    
                  "anthropic/claude-haiku-4.5"     
                  "anthropic/claude-opus-4.1"      

                  # OpenAI
                  "openai/gpt-4.1"                 
                  "openai/gpt-4o"                  
                  "openai/gpt-4o-mini"             

                  # Google Gemini
                  "google/gemini-2.5-pro"          
                  "google/gemini-2.5-flash"        
                  "google/gemini-2.5-pro-exp-03-25:free" 

                  # DeepSeek 
                  "deepseek/deepseek-r1"           
                  "deepseek/deepseek-r1:free"      

                  # Meta Llama 
                  "meta-llama/llama-4-maverick:free"      
                  "meta-llama/llama-3.3-70b-instruct:free"
                ];
                extra_request_body = {
                  temperature = 0;
                  max_tokens = 4096;
                };
              };
            };
          };
        };
        codecompanion = {
          enable = true;
          settings = {
            # Configure adapters using the new http structure
            adapters = {
              http = {
                anthropic = {
                  __raw = ''
                    function()
                      return require("codecompanion.adapters").extend("anthropic", {
                        env = {
                          api_key = "ANTHROPIC_API_KEY",
                        },
                      })
                    end
                  '';
                };
                openai = {
                  __raw = ''
                    function()
                      return require("codecompanion.adapters").extend("openai", {
                        env = {
                          api_key = "OPENAI_API_KEY",
                        },
                      })
                    end
                  '';
                };
                openrouter = {
                  __raw = ''
                    function()
                      return require("codecompanion.adapters").extend("openai", {
                        env = {
                          api_key = "OPENROUTER_API_KEY",
                        },
                        url = "https://openrouter.ai/api/v1/chat/completions",
                        schema = {
                          model = {
                            default = "anthropic/claude-4.5-sonnet",
                          },
                        },
                      })
                    end
                  '';
                };
              };
            };
            # Set strategies to use specific adapters
            strategies = {
              chat = {
                adapter = "anthropic";
              };
              inline = {
                adapter = "anthropic";
              };
            };
            # Enable debug logging and other options
            opts = {
              log_level = "DEBUG";
              send_code = true;
              use_default_actions = true;
              use_default_prompts = true;
            };
            # Configure display settings for better autocomplete
            display = {
              action_palette = {
                provider = "default";
                opts = {
                  show_default_prompt_library = true;
                };
              };
              chat = {
                window = {
                  layout = "vertical";
                  opts = {
                    breakindent = true;
                  };
                };
              };
            };
          };
        };
        orgmode = {
          enable = true;
          settings = {
            org_agenda_files = [ "~/Documents/Org-Mode/*.org" ];
            org_default_notes_file = "~/Documents/Org-Mode/notes.org";
            org_todo_keywords = [ "TODO" "NEXT" "DOING" "|" "DONE" ];
          };
        };
        which-key.enable = true;
        telescope.enable = true;
        treesitter = {
          enable = true;
          grammarPackages = with pkgs.vimPlugins.nvim-treesitter.builtGrammars; [
            lua
            nix
            python
            json
            yaml
            markdown
            markdown_inline
            bash
            javascript
            html
            css
          ];
          settings = {
            indent.enable = true;
          };
        };
        treesitter-textobjects.enable = true;
        lsp = {
          enable = true;
          servers = {
            lua_ls.enable = true;
            pyright.enable = true;
            jsonls.enable = true;
            nil_ls.enable = true;
            bashls.enable = true;
            # Disabled: nixpkgs currently ships a broken pnpmDeps hash for
            # typescript-language-server 6.0.2, breaking the build. Re-enable
            # once that's fixed upstream.
            ts_ls.enable = true;
          };
        };
        # Enable nvim-cmp for CodeCompanion autocomplete
        cmp = {
          enable = true;
          settings = {
            completion = {
              completeopt = "menu,menuone,noinsert";
            };
            preselect = "None";
            sources = [
              { name = "nvim_lsp"; }
              { name = "luasnip"; }
              { name = "buffer"; }
              { name = "path"; }
            ];
            mapping = {
              __raw = ''
                {
                  ['<C-b>'] = cmp.mapping.scroll_docs(-4),
                  ['<C-f>'] = cmp.mapping.scroll_docs(4),
                  ['<C-Space>'] = cmp.mapping.complete(),
                  ['<C-e>'] = cmp.mapping.abort(),
                  ['<CR>'] = cmp.mapping.confirm({ select = true }),
                  ['<Tab>'] = cmp.mapping(function(fallback)
                    if cmp.visible() then
                      cmp.select_next_item()
                    elseif luasnip and luasnip.expand_or_jumpable() then
                      luasnip.expand_or_jump()
                    else
                      fallback()
                    end
                  end, { 'i', 's' }),
                  ['<S-Tab>'] = cmp.mapping(function(fallback)
                    if cmp.visible() then
                      cmp.select_prev_item()
                    elseif luasnip and luasnip.jumpable(-1) then
                      luasnip.jump(-1)
                    else
                      fallback()
                    end
                  end, { 'i', 's' }),
                  ['<Down>'] = cmp.mapping(function(fallback)
                    if cmp.visible() then
                      cmp.select_next_item()
                    else
                      fallback()
                    end
                  end, { 'i', 's', 'c' }),
                  ['<Up>'] = cmp.mapping(function(fallback)
                    if cmp.visible() then
                      cmp.select_prev_item()
                    else
                      fallback()
                    end
                  end, { 'i', 's', 'c' }),
                }
              '';
            };
          };
        };
        luasnip.enable = true;
        comment.enable = true;
        nvim-autopairs.enable = true;
        nvim-surround.enable = true;
        # indent-blankline.enable = true;
        gitsigns.enable = true;
        diffview = {
          enable = true;
          settings = {
            # Remove hg_cmd since it's not available and not needed
            # hg_cmd = "hg";  # Commented out to avoid warning
          };
        };
        lualine.enable = true;
        bufferline.enable = true;
        colorizer.enable = true;
        dressing.enable = true;
        oil.enable = true;
        flash.enable = true;
        visual-multi.enable = true;
        web-devicons.enable = true;
        yanky.enable = true;
      };
    };
    nnn = {
      enable = true;
      package = pkgs.nnn.override ({ withNerdIcons = true; });
      extraPackages = with pkgs; [
        mediainfo
        ffmpegthumbnailer
        sxiv
        nsxiv
        file
        zathura
        tree
        # Essential dependencies for preview-tui plugin
        bat
        ueberzug
        chafa
        viu
        # catimg  # Disabled due to CMake compatibility issues
        (catimg.overrideAttrs (oldAttrs: {
          nativeBuildInputs = (oldAttrs.nativeBuildInputs or []) ++ [ cmake ];
          cmakeFlags = (oldAttrs.cmakeFlags or []) ++ [ "-DCMAKE_POLICY_VERSION_MINIMUM=3.5" ];
        }))
        timg
        glow
        lowdown
        w3m
        lynx
        elinks
        pistol
      ];
      plugins = {
        mappings = {
          #f = "finder";
          #o = "fzopen";
          n = "nuke";
          p = "preview-tui";
          #s = "-!printf $PWD/$nnn|wl-copy*";
          #d = "";
        };
        src = ./plugins/nnn;
        #src = (pkgs.fetchFromGitHub {
        #  owner = "jarun";
        #  repo = "nnn";
        #  rev = "v4.0";
        #  sha256 = "sha256-Hpc8YaJeAzJoEi7aJ6DntH2VLkoR6ToP6tPYn3llR7k=";
        #}) + "/plugins";
      };
    };
    radio-active = {
      enable = true;
    };
    tuios = {
      enable = true;
    };
    yazi = {
      enable = true;
      shellWrapperName = "y";
      plugins = {
        inherit (pkgs.yaziPlugins) vcs-files;
        git = {
          package = pkgs.yaziPlugins.git;
          setup = true; # generates require("git"):setup() in init.lua
        };
      };
      keymap = {
        mgr.prepend_keymap = [
          { on = [ "g" "c" ]; run = "plugin vcs-files"; desc = "Show Git file changes"; }
        ];
      };
      settings = {
        plugin = {
          # Register git.yazi as a fetcher for files and directories
          prepend_fetchers = [
            { url = "*"; run = "git"; group = "git"; }
            { url = "*/"; run = "git"; group = "git"; }
          ];
        };
        opener = {
          # Org files - Neovim as default, but other editors available
          org-edit = [
            { run = "nvim %s"; block = true; orphan = true; desc = "Neovim (current terminal)"; }
            { run = "kitty -e nvim %s"; desc = "Neovim (new window)"; }
            { run = "kitty -e hx %s"; desc = "Helix (new window)"; }
            { run = "emacs %s"; orphan = true; desc = "Emacs (nixpkgs)"; }
            { run = "code %s"; orphan = true; desc = "VS Code (nixpkgs)"; }
            { run = "cursor %s"; orphan = true; desc = "Cursor (nixpkgs)"; }
            { run = "zeditor %s"; orphan = true; desc = "Zed Editor (nixpkgs)"; }
            { run = "kate %s"; orphan = true; desc = "Kate (nixpkgs)"; }
            { run = "lapce %s"; orphan = true; desc = "Lapce (nixpkgs)"; }
            { run = "ghostwriter %s"; orphan = true; desc = "Ghostwriter (nixpkgs)"; }
            { run = "apostrophe %s"; orphan = true; desc = "Apostrophe (nixpkgs)"; }
            { run = "retext %s"; orphan = true; desc = "ReText (nixpkgs)"; }
            { run = "okular %s"; orphan = true; desc = "Okular (nixpkgs)"; }
            { run = "onlyoffice-desktopeditors %s"; orphan = true; desc = "OnlyOffice (nixpkgs)"; }
            { run = "flatpak run org.onlyoffice.desktopeditors %s"; orphan = true; desc = "OnlyOffice (flatpak)"; }
            { run = "${config.home.homeDirectory}/.config/scripts/app-picker.sh %s"; desc = "Application Picker"; }
          ];

          # Text files
          edit = [
            { run = "$EDITOR %s"; block = true; for = "unix"; desc = "Default Editor (current terminal)"; }
            { run = "kitty -e nvim %s"; desc = "Neovim (new window)"; }
            { run = "kitty -e hx %s"; desc = "Helix (new window)"; }
            { run = "emacs %s"; orphan = true; desc = "Emacs (nixpkgs)"; }
            { run = "code %s"; orphan = true; desc = "VS Code (nixpkgs)"; }
            { run = "cursor %s"; orphan = true; desc = "Cursor (nixpkgs)"; }
            { run = "zeditor %s"; orphan = true; desc = "Zed Editor (nixpkgs)"; }
            { run = "kate %s"; orphan = true; desc = "Kate (nixpkgs)"; }
            { run = "lapce %s"; orphan = true; desc = "Lapce (nixpkgs)"; }
            { run = "ghostwriter %s"; orphan = true; desc = "Ghostwriter (nixpkgs)"; }
            { run = "apostrophe %s"; orphan = true; desc = "Apostrophe (nixpkgs)"; }
            { run = "retext %s"; orphan = true; desc = "ReText (nixpkgs)"; }
            { run = "okular %s"; orphan = true; desc = "Okular (nixpkgs)"; }
            { run = "onlyoffice-desktopeditors %s"; orphan = true; desc = "OnlyOffice (nixpkgs)"; }
            { run = "flatpak run org.onlyoffice.desktopeditors %s"; orphan = true; desc = "OnlyOffice (flatpak)"; }
            { run = "${config.home.homeDirectory}/.config/scripts/app-picker.sh %s"; desc = "Application Picker"; }
          ];
          
          # Images
          image = [
            { run = "gwenview %s"; orphan = true; desc = "Gwenview (nixpkgs)"; }
            { run = "firefox %s"; orphan = true; desc = "Firefox (nixpkgs)"; }
            { run = "flatpak run org.mozilla.firefox %s"; orphan = true; desc = "Firefox (flatpak)"; }
            { run = "${config.home.homeDirectory}/.config/scripts/app-picker.sh %s"; desc = "Application Picker"; }
          ];
          
          # Videos
          video = [
            { run = "mpv %s"; orphan = true; desc = "MPV (nixpkgs)"; }
            { run = "vlc %s"; orphan = true; desc = "VLC (nixpkgs)"; }
            { run = "flatpak run org.videolan.VLC %s"; orphan = true; desc = "VLC (flatpak)"; }
            { run = "${config.home.homeDirectory}/.config/scripts/app-picker.sh %s"; desc = "Application Picker"; }
          ];
          
          # Audio
          audio = [
            { run = "mpv %s"; orphan = true; desc = "MPV (nixpkgs)"; }
            { run = "vlc %s"; orphan = true; desc = "VLC (nixpkgs)"; }
            { run = "flatpak run org.videolan.VLC %s"; orphan = true; desc = "VLC (flatpak)"; }
            { run = "${config.home.homeDirectory}/.config/scripts/app-picker.sh %s"; desc = "Application Picker"; }
            ];
          
          # PDFs
          pdf = [
            { run = "okular %s"; orphan = true; desc = "Okular (nixpkgs)"; }
            { run = "evince %s"; orphan = true; desc = "Evince (nixpkgs)"; }
            { run = "pdfarranger %s"; orphan = true; desc = "PDFArranger (nixpkgs)"; }
            { run = "pdfchain %s"; orphan = true; desc = "PDFChain (nixpkgs)"; }
            { run = "xournalpp %s"; orphan = true; desc = "Xournal++ (nixpkgs)"; }
            { run = "flatpak run com.github.xournalpp.xournalpp %s"; orphan = true; desc = "Xournal++ (flatpak)"; }
            { run = "libreoffice --draw %s"; orphan = true; desc = "LibreOffice Draw (nixpkgs)"; }
            { run = "flatpak run org.libreoffice.LibreOffice --draw %s"; orphan = true; desc = "LibreOffice Draw (flatpak)"; }
            { run = "onlyoffice-desktopeditors %s"; orphan = true; desc = "OnlyOffice (nixpkgs)"; }
            { run = "flatpak run org.onlyoffice.desktopeditors %s"; orphan = true; desc = "OnlyOffice (flatpak)"; }
            { run = "firefox %s"; orphan = true; desc = "Firefox (nixpkgs)"; }
            { run = "flatpak run org.mozilla.firefox %s"; orphan = true; desc = "Firefox (flatpak)"; }
            { run = "${config.home.homeDirectory}/.config/scripts/app-picker.sh %s"; desc = "Application Picker"; }
          ];
          
          # Documents
          document = [
            { run = "libreoffice %s"; orphan = true; desc = "LibreOffice (nixpkgs)"; }
            { run = "flatpak run org.libreoffice.LibreOffice %s"; orphan = true; desc = "LibreOffice (flatpak)"; }
            { run = "onlyoffice-desktopeditors %s"; orphan = true; desc = "OnlyOffice (nixpkgs)"; }
            { run = "flatpak run org.onlyoffice.desktopeditors %s"; orphan = true; desc = "OnlyOffice (flatpak)"; }
            { run = "${config.home.homeDirectory}/.config/scripts/app-picker.sh %s"; desc = "Application Picker"; }
          ];
          
          # Archives
          archive = [
            { run = "ark %s"; orphan = true; desc = "Ark (nixpkgs)"; }
            { run = "${config.home.homeDirectory}/.config/scripts/app-picker.sh %s"; desc = "Application Picker"; }
          ];
          
          # Web links
          web = [
            { run = "firefox %s"; orphan = true; desc = "Firefox (nixpkgs)"; }
            { run = "flatpak run org.mozilla.firefox %s"; orphan = true; desc = "Firefox (flatpak)"; }
            { run = "${config.home.homeDirectory}/.config/scripts/app-picker.sh %s"; desc = "Application Picker"; }
          ];
          
          # Reveal in file manager
          reveal = [
            { run = "nautilus %s"; orphan = true; desc = "Nautilus (nixpkgs)"; }
            { run = "dolphin %s"; orphan = true; desc = "Dolphin (nixpkgs)"; }
            { run = "thunar %s"; orphan = true; desc = "Thunar (nixpkgs)"; }
            { run = "pcmanfm %s"; orphan = true; desc = "PCManFM (nixpkgs)"; }
            { run = "${config.home.homeDirectory}/.config/scripts/app-picker.sh %s"; desc = "Application Picker"; }
          ];
        };

        open = {
          # Use prepend_rules to add only custom rules without overriding Yazi's preset rules
          # This keeps our config minimal and automatically benefits from Yazi's built-in rules
          prepend_rules = [
            # Org-mode files - use custom org-edit opener (not in Yazi's preset)
            { url = "*.org"; use = [ "org-edit" "reveal" ]; }

            # PDF files - use custom pdf opener
            { mime = "application/pdf"; use = [ "pdf" "reveal" ]; }

            # Office document MIME types - must be prepended before Yazi's application/zip rule
            # NOTE: Yazi v0.4.0+ strips 'vnd.' prefix internally, so rules must NOT include 'vnd.'
            { mime = "application/oasis.opendocument.presentation"; use = [ "document" "reveal" ]; }
            { mime = "application/oasis.opendocument.text"; use = [ "document" "reveal" ]; }
            { mime = "application/oasis.opendocument.spreadsheet"; use = [ "document" "reveal" ]; }
            { mime = "application/openxmlformats-officedocument.presentationml.presentation"; use = [ "document" "reveal" ]; }
            { mime = "application/openxmlformats-officedocument.wordprocessingml.document"; use = [ "document" "reveal" ]; }
            { mime = "application/openxmlformats-officedocument.spreadsheetml.sheet"; use = [ "document" "reveal" ]; }
            { mime = "application/msword"; use = [ "document" "reveal" ]; }
            { mime = "application/ms-excel"; use = [ "document" "reveal" ]; }
            { mime = "application/ms-powerpoint"; use = [ "document" "reveal" ]; }
          ];
        };
      };
    };
    zellij = {
      enable = true;
      # Leave Herdr's default prefix available in every Zellij mode.
      settings.keybinds.unbind = [ "Ctrl b" ];
    };
    satty = {
      enable = true;
      settings = {
        general = {
          fullscreen = true;
          corner-roundness = 12;
          initial-tool = "brush";
          actions-on-enter = [ "save-to-file" "exit" ];
          output-filename = "/home/${username}/Pictures/satty-%Y-%m-%d_%H-%M-%S.png";
        };
        color-palette = {
          palette = [
            "#ff6b6b"  # Red
            "#4ecdc4"  # Teal
            "#45b7d1"  # Blue
            "#96ceb4"  # Green
            "#feca57"  # Yellow
            "#ff9ff3"  # Pink
            "#54a0ff"  # Light Blue
            "#5f27cd"  # Purple
            "#00d2d3"  # Cyan
            "#ff9f43"  # Orange
          ];
        };
      };
    };
  };

  services = {
    caffeine.enable = lib.mkForce false;

    tomat.enable = true;
  };

  systemd.user.services."import-wayland-environment" =
    let
      importScript = pkgs.writeShellScript "import-wayland-environment" ''#!/usr/bin/env bash
        set -eu

        find_wayland_display() {
          if [ -n "''${WAYLAND_DISPLAY:-}" ]; then
            return 0
          fi
          if [ -n "''${XDG_RUNTIME_DIR:-}" ]; then
            guess=$(ls "''${XDG_RUNTIME_DIR}"/wayland-* 2>/dev/null | head -n1 || true)
            if [ -n "$guess" ]; then
              export WAYLAND_DISPLAY="$(basename "$guess")"
              return 0
            fi
          fi
          return 1
        }

        for _ in $(seq 1 20); do
          if find_wayland_display; then
            break
          fi
          sleep 0.25
        done

        if [ -z "''${DISPLAY:-}" ] && [ -n "''${WAYLAND_DISPLAY:-}" ]; then
          export DISPLAY=":0"
        fi

        if [ -z "''${XDG_CURRENT_DESKTOP:-}" ]; then
          if [ -n "''${DESKTOP_SESSION:-}" ]; then
            export XDG_CURRENT_DESKTOP="''${DESKTOP_SESSION}"
          else
            export XDG_CURRENT_DESKTOP="WaylandSession"
          fi
        fi

        systemctl --user import-environment DISPLAY WAYLAND_DISPLAY XDG_CURRENT_DESKTOP || true
        dbus-update-activation-environment --systemd DISPLAY WAYLAND_DISPLAY XDG_CURRENT_DESKTOP || true

        # Restart portal backends to ensure they see the updated environment
        systemctl --user start --no-block xdg-desktop-portal-kde.service || true
        systemctl --user restart --no-block xdg-desktop-portal.service || true
      '';
    in {
      Unit = {
        Description = "Import Wayland environment for portals";
        PartOf = [ "graphical-session.target" ];
        After = [ "graphical-session.target" ];
      };
      Service = {
        Type = "oneshot";
        ExecStart = importScript;
        RemainAfterExit = false;
      };
      Install = {
        WantedBy = [ "graphical-session.target" ];
      };
    };
  
  home.sessionVariables = {
    # NNN_OPENER = "/home/${user}/scripts/file-ops/linkhandler.sh";
    # NNN_FCOLORS = "$BLK$CHR$DIR$EXE$REG$HARDLINK$SYMLINK$MISSING$ORPHAN$FIFO$SOCK$OTHER";
    NNN_TRASH = 1;
    NNN_FIFO = "/tmp/nnn.fifo";
    
    # API Keys for Neovim plugins (overridden by ~/.env.secrets if it exists)
    AVANTE_ANTHROPIC_API_KEY = "";
    AVANTE_OPENAI_API_KEY = "";
    AVANTE_OPENROUTER_API_KEY = "";
    ANTHROPIC_API_KEY = "";
    OPENAI_API_KEY = "";
    OPENROUTER_API_KEY = "";
  };

  # Home Manager can also manage your environment variables through
  # 'home.sessionVariables'. If you don't want to manage your shell through Home
  # Manager then you have to manually source 'hm-session-vars.sh' located at
  # either
  #
  #  ~/.nix-profile/etc/profile.d/hm-session-vars.sh
  #
  # or
  #
  #  ~/.local/state/nix/profiles/profile/etc/profile.d/hm-session-vars.sh
  #
  # or
  #
  #  /etc/profiles/per-user/${user}/etc/profile.d/hm-session-vars.sh
  #
  
  # Let Home Manager install and manage itself.
  programs.home-manager.enable = true;
}
