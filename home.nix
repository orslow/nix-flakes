{
  config,
  lib,
  pkgs,
  pkgs-unstable,
  fenixPkgs,
  claudeCodePkgs,
  minimal, # flake.nix 의 mkHomeArgs 에서 호스트별로 지정
  ...
}:
let
  ankitui = pkgs.rustPlatform.buildRustPackage {
    pname = "ankitui";
    version = "0.1.0";

    src = pkgs.fetchFromGitHub {
      owner = "funcpp";
      repo = "ankitui";
      rev = "49da37ea6a8bc444b04602320cc3a1ed7a52eab4";
      hash = "sha256-mUsIGmLcGuFBXwdJvd89koq7tiJc2CzrAGs1TSG/F58=";
    };

    cargoHash = "sha256-N3MOlHogJhKvO9+GYFWVPOfyUAGgm84PKsf+gFer4Wg=";

    nativeBuildInputs = [ pkgs.pkg-config ];

    meta = {
      description = "A TUI client for Anki using AnkiConnect";
      mainProgram = "ankitui";
    };
  };

  # 프롬프트용 kube context 표시 부품
  # v1.0.0 태그의 fish 스크립트는 미완성(함수명 불일치 등)이라 수정된 master 커밋으로 핀
  kube-ps1-src = pkgs.fetchFromGitHub {
    owner = "jonmosco";
    repo = "kube-ps1";
    rev = "52bd1ecf61a9640e743281efe3a66330e64b3574";
    hash = "sha256-6li6p3NHqwufje7L5Jkxx8yvz8VqpnwCEjweduvXosQ=";
  };

  # nerd-fonts.meslo-lg 는 전체 변형을 담아 약 204MB -> alacritty 가 쓰는 MesloLGS 4개만 받음 (약 11MB)
  meslo-lgs-nerd-font = pkgs.linkFarm "meslo-lgs-nerd-font-3.4.0" (
    lib.mapAttrs'
      (
        style: hash:
        let
          file = "MesloLGSNerdFont-${lib.replaceStrings [ "-" ] [ "" ] style}.ttf";
        in
        lib.nameValuePair "share/fonts/truetype/${file}" (
          pkgs.fetchurl {
            url = "https://raw.githubusercontent.com/ryanoasis/nerd-fonts/v3.4.0/patched-fonts/Meslo/S/${style}/${file}";
            inherit hash;
          }
        )
      )
      {
        Regular = "sha256-RK6baHY5wVKezQHl0K6NmPOzDLILArvk5tn7R0yN7jY=";
        Bold = "sha256-l5l4ipYGYEXD9T8uW8vjdsa5rblRTjJ2zISsQtixdtA=";
        Italic = "sha256-Pe3hffFuYqva6Z6n8ToUy8OR4syUKcjfobU0nnh1jpw=";
        Bold-Italic = "sha256-c0lWREvALI6g5/fv/kbGFvLkknNMav6RBJ5HNdUiVCw=";
      }
  );
in
{
  # imports = [
  #   ./configs
  # ];

  xdg = {
    enable = true;
    configFile = {
      # nix-darwin 이 없는 호스트에서는 여기서 flakes 활성화
      "nix/nix.conf" = lib.mkIf minimal {
        text = "experimental-features = nix-command flakes\n";
      };
      "vim/vimrc".text = ''
        if has('gui_running')
          set guifont=MesloLGS\ Nerd\ Font:h14
          set lines=80 columns=160
          set sol
          set nu
          set rnu
          set cul
          set so=4
          set hls
          set is
          set ic
          set scs
          set spr
          set sb
          set ai
        endif
      '';
    };
  };

  home = {
    stateVersion = "26.05";

    packages =
      with pkgs;
      [
        # move to mise
        # (databricks-cli.overrideAttrs (_: {
        #   doCheck = false;
        # }))
        gnumake42
        jq
        # leveldb
        # monitorcontrol
        unzip
        wget
        zip
        zstd
      ]
      ++ lib.optionals minimal [ meslo-lgs-nerd-font ]
      # minimal 호스트에서 제외
      ++ lib.optionals (!minimal) (
        with pkgs-unstable;
        [
          tailscale
          # mtr-gui
          # firefox
          # slack
          # notion-app
          # raycast
        ]
      )
      ++ lib.optionals (!minimal) [
        pkgs.anki-bin
        pkgs.appcleaner
        pkgs.awscli2
        pkgs.blueutil
        pkgs.bun
        pkgs.dbeaver-bin
        pkgs.difftastic
        pkgs.dive
        pkgs.duckdb
        pkgs.htop
        pkgs.kubectl
        pkgs.kubectx
        pkgs.kubernetes-helm
        pkgs.mysql84
        pkgs.nerd-fonts.meslo-lg
        pkgs.packer
        pkgs.podman
        pkgs.podman-compose
        pkgs.postgresql
        pkgs.protobuf
        pkgs.rectangle
        pkgs.saml2aws
        pkgs.scdoc
        pkgs.shellcheck
        pkgs.sqlite
        pkgs.tree
        pkgs.uv
        pkgs.vault
        pkgs.watch
        pkgs.yq-go
        # 글로벌 Rust 폴백: devShell 밖에서 rust-analyzer 가 cargo check/clippy/rustfmt 를
        # 실행할 수 있게 함. devShell 안에서는 nix develop 이 PATH 앞에 붙어 무시됨
        # fenix 는 rustup 공식 바이너리를 그대로 받아 하나로 묶음 -> 소스 빌드 없음
        (fenixPkgs.stable.withComponents [
          "cargo"
          "clippy"
          # rust-analyzer 를 툴체인에 포함시켜야 proc-macro ABI 가 rustc 와 일치함
          "rust-analyzer"
          "rust-src"
          # fenix 의 rustc 는 rust-std 를 포함한 wrapper -> rust-std 별도 지정 불필요
          "rustc"
          "rustfmt"
        ])
        # 글로벌 Haskell: ghci 에서 바로 import 할 라이브러리를 GHC 에 묶음 (목록 추가 후 rebuild)
        # HLS(nixvim)와 GHC 버전 일치 필요 -> 반드시 같은 haskellPackages 세트 사용
        (pkgs.haskellPackages.ghcWithPackages (p: [ ]))
        pkgs.haskellPackages.cabal-install
        ankitui
      ];

    file = {
      "Library/KeyBindings/DefaultKeyBinding.dict".text = ''
        {
          "₩" = ("insertText:", "`");
        }
      '';
      ".claude/keybindings.json".source = ./claude/keybindings.json; # Shift+Enter(=alt+enter sequence from alacritty) → newline
      ".claude/commands/commit.md".source = ./claude/commands/commit.md; # copied from https://github.com/anthropics/claude-code/blob/main/plugins/commit-commands/commands/commit.md
      ".claude/commands/commit-push-pr.md".source = ./claude/commands/commit-push-pr.md; # copied from https://github.com/anthropics/claude-code/blob/main/plugins/commit-commands/commands/commit-push-pr.md, add explanation to create Draft PR
      ".claude/commands/pr.md".source = ./claude/commands/pr.md;
      ".claude/commands/jira.md".source = ./claude/commands/jira.md;
      # ".claude/settings.json".source = ./claude/settings.json;
    };
  };

  targets = {
    darwin = {
      # https://github.com/nix-community/home-manager/issues/6120
      # keybindings = {
      #   "₩" = "`";
      #   "~\010" = "deleteWordBackward:";
      #   "~v" = "pageUp:";
      #   "^s" = "deleteWordBackward:";
      # };
    };
  };

  # nix.gc 모듈은 nix 패키지를 따로 끌고 와서, 설치된 nix 를 쓰는 agent 를 직접 선언
  launchd.agents.nix-gc = lib.mkIf minimal {
    enable = true;
    config = {
      ProgramArguments = [
        "/nix/var/nix/profiles/default/bin/nix-collect-garbage"
        "--delete-older-than"
        "7d"
      ];
      StartCalendarInterval = [
        {
          Weekday = 0;
          Hour = 3;
          Minute = 0;
        }
      ];
    };
  };

  programs = {
    claude-code = {
      enable = true;
      package = claudeCodePkgs.claude-code;
      # 외부 소스 플러그인은 enabledPlugins만으론 설치 기록(installed_plugins.json)이 안 남음
      # -> --plugin-dir 래퍼로 직접 로드 (datadog@inline, claude-plugins-official의 datadog과 동일 커밋)
      plugins = [
        (pkgs.fetchFromGitHub {
          owner = "datadog-labs";
          repo = "claude-code-plugin";
          rev = "195f570c002beab3d7bd342739034d0019aa4863"; # 0.7.17
          hash = "sha256-PlnDYDWyZVf8qPaVInqjtrcRrRDAESd3wV7VCFgDtDE=";
        })
        # eli5: claude-plugins-community 저장소의 하위 디렉터리
        "${
          pkgs.fetchFromGitHub {
            owner = "anthropics";
            repo = "claude-plugins-community";
            rev = "f4c9452f5ca091f1be7064d9faab1b001ea21645";
            hash = "sha256-iKvIn5H0+zoAB9svNl3v2Mss3akRF2WqiokgzcidegU=";
          }
        }/eli5"
        # frontend-design: claude-plugins-official 저장소의 하위 디렉터리
        "${
          pkgs.fetchFromGitHub {
            owner = "anthropics";
            repo = "claude-plugins-official";
            rev = "e6143c9807a001832badb63e89d58ffe25d542ec";
            hash = "sha256-J6JgsD2V+fAhCLACVcAM/z+60QNuF5W99SzcHkG1g1w=";
          }
        }/plugins/frontend-design"
      ];
      # plugins = [ ./claude/plugins/agents-skills ];
      # context = ./claude/CLAUDE.md;
      # commandsDir = ./claude/commands;

      # 아래 settings는 ~/.claude/settings.json을 nix store 심링크로 대체함.
      # 즉 /config나 /plugin UI에서 바꾼 값은 저장되지 않으니 여기서 관리할 것.
      settings = {
        env = {
          CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS = "1";
          # datadog 플러그인 MCP 도메인 (US1). 플러그인이 읽기 전용이라 ddsetup 대신 env로 설정
          DD_MCP_DOMAIN = "mcp.datadoghq.com";
        };

        permissions = {
          defaultMode = "auto";
        };

        theme = "light-daltonized";
        tui = "default";
        model = "claude-opus-5-6";
        # effortLevel = "medium";
        alwaysThinkingEnabled = true;
        outputStyle = "Concise";
        askUserQuestionTimeout = "5m";
        # skipDangerousModePermissionPrompt = true;

        # 조직 제공 claude.ai 커넥터는 제거 불가 -> 이름으로 숨김
        # (URL 패턴은 datadog 플러그인 MCP와 같은 호스트라 함께 막히므로 사용 금지)
        deniedMcpServers = [ { serverName = "claude.ai Datadog"; } ];
      };
    };
    fish = {
      enable = !minimal;
      plugins = [
        {
          # kube-ps1은 fisher식 디렉토리 구조가 아니라 conf.d 레이아웃으로 래핑
          name = "kube-ps1";
          src = pkgs.runCommand "kube-ps1-fish" { } ''
            mkdir -p $out/conf.d
            cp ${kube-ps1-src}/kube-ps1.fish $out/conf.d/
          '';
        }
      ];
      functions = {
        # 시작용 커스텀 프롬프트: 경로 + git + kube context, 취향대로 수정
        fish_prompt = ''
          set -l last_status $status
          echo -n (set_color blue)(prompt_pwd)(set_color normal)(fish_vcs_prompt) (kube_ps1)
          if test $last_status -ne 0
            echo -n (set_color red)"[$last_status]"(set_color normal)
          end
          echo -n ' > '
        '';
      };
    };

    jujutsu = {
      enable = !minimal;
    };

    dircolors = {
      enable = true;
      settings = {
        DIR = "38;2;30;100;180";
        LINK = "38;2;0;130;130";
        EXEC = "38;2;160;40;40";
      };
    };

    alacritty = {
      enable = true;
      # minimal 호스트는 앱을 직접 설치하고 설정 파일만 생성
      package =
        if minimal then
          null
        else
          pkgs.alacritty.overrideAttrs (old: rec {
            # Korean IME composition fix (orslow/alacritty fork)
            src = pkgs.fetchFromGitHub {
              owner = "orslow";
              repo = "alacritty";
              rev = "d9ba37c931e94cf2b17663c4792efe8de5f5ce33";
              hash = "sha256-aiuu9avb3FBwbzBBHuc1be+z9t4bSfRF77GqZd2JC8Y=";
            };
            cargoDeps = pkgs.rustPlatform.fetchCargoVendor {
              inherit src;
              hash = "sha256-M+DR3LKOW7GvYqOwvwsIgSDtqnuyQi2XMba8SCjfwJc=";
            };
          });
      settings = {
        window = {
          padding = {
            x = 3;
            y = 3;
          };
        };
        scrolling = {
          history = 100000;
        };
        env = {
          TERM = "xterm-256color";
        };
        font = {
          size = 13;
          normal = {
            family = "MesloLGS Nerd Font";
            style = "Regular";
          };
          bold = {
            family = "MesloLGS Nerd Font";
            style = "Bold";
          };
        };
        cursor = {
          style = {
            shape = "Block";
            blinking = "Off";
          };
        };
        keyboard.bindings = [
          # Shift+Return sends ESC+Enter
          {
            key = "Return";
            mods = "Shift";
            chars = "\\u001B\\r";
            # mode = "~Alt";
          }
          # 한글(두벌식) 입력 상태에서도 Cmd 단축키 동작 (alacritty는 입력된 글자로 바인딩을 비교함)
          # Cmd+c
          {
            key = "ㅊ";
            mods = "Command";
            action = "Copy";
          }
          # Cmd+v
          {
            key = "ㅍ";
            mods = "Command";
            mode = "~Vi";
            action = "Paste";
          }
          # Cmd+v
          {
            key = "ㅍ";
            mods = "Command";
            mode = "Vi|Search";
            action = "Paste";
          }
          # Cmd+f
          {
            key = "ㄹ";
            mods = "Command";
            mode = "~Search";
            action = "SearchForward";
          }
          # Cmd+b
          {
            key = "ㅠ";
            mods = "Command";
            mode = "~Search";
            action = "SearchBackward";
          }
          # Cmd+t
          {
            key = "ㅅ";
            mods = "Command";
            action = "CreateNewTab";
          }
          # Cmd+n
          {
            key = "ㅜ";
            mods = "Command";
            action = "CreateNewWindow";
          }
          # Cmd+w
          {
            key = "ㅈ";
            mods = "Command";
            action = "Quit";
          }
          # Cmd+k
          {
            key = "ㅏ";
            mods = "Command";
            mode = "~Vi|~Search";
            chars = "\\u000C";
          }
          # Cmd+k
          {
            key = "ㅏ";
            mods = "Command";
            mode = "~Vi|~Search";
            action = "ClearHistory";
          }
        ];
        colors = {
          primary = {
            foreground = "0x000000";
            background = "0xFFFFFF";
          };
          cursor = {
            cursor = "0x9a9a9a";
            text = "0xfffefe";
          };
          normal = {
            black = "0x000000";
            red = "0xc91b00";
            green = "0x00c200";
            yellow = "0xc7c400";
            blue = "0x0225c7";
            magenta = "0xc930c7";
            cyan = "0x00c5c7";
            white = "0xc7c7c7";
          };
          bright = {
            black = "0x000000";
            red = "0xc91b00";
            green = "0x00c200";
            yellow = "0xc7c400";
            blue = "0x0225c7";
            magenta = "0xc930c7";
            cyan = "0x00c5c7";
            white = "0xc7c7c7";
          };
        };
      };
    };

    bat = {
      enable = true;
    };

    direnv = {
      enable = true;
      enableZshIntegration = true;
    };

    # firefox = {
    #   enable = true;
    # };

    fd = {
      enable = true;
      ignores = [
        ".git/"
      ];
    };

    fzf = {
      enable = true;
      enableZshIntegration = true;
    };

    git = {
      enable = true;
      # minimal 호스트는 Xcode Command Line Tools 의 /usr/bin/git 사용 (설정 파일만 생성)
      package = if minimal then null else pkgs.git;
      settings = {
        user = {
          name = "Jueon Park";
          email = if minimal then "juuueon@gmail.com" else "jueon.park@devsisters.com";
        };
        alias = {
          a = "add";
          aa = "add --all";
          ap = "add --patch";
          b = "branch";
          bb = "branch --sort=-committerdate --format='%(HEAD) %(color:bold blue)%(refname:short)%(color:reset) - %(color:green)%(committerdate:relative)%(color:reset) - %(contents:subject)'";
          c = "commit -v";
          ca = "commit --amend";
          cane = "commit --amend --no-edit";
          co = "checkout";
          cob = "checkout -b";
          cp = "cherry-pick";
          d = "diff";
          f = "fetch";
          l = "log";
          lg = "log --graph --abbrev-commit --decorate --date=short --format=format:'%C(bold blue)%h%C(reset) - %C(bold black)(%ad)%C(reset) %C(red)%s%C(reset) %C(black)- %an%C(reset)%C(blue)%d%C(reset)' --all";
          lgpt = "log --pretty=format:'%h %s' --graph";
          lo = "log --oneline";
          lol = "log --graph --decorate --pretty=oneline --abbrev-commit";
          lola = "log --graph --decorate --pretty=oneline --abbrev-commit --all";
          pl = "pull";
          pr = "pull --rebase";
          publish = "!f() { git push --set-upstream \${1:-origin} $(git rev-parse --abbrev-ref HEAD); }; f";
          s = "status";
          ss = "status --short";
          ssb = "status --short --branch";
          sw = "switch";
          swc = "switch -c";
        };
        core = {
          editor = "nvim";
        };
      };
      ignores = [
        ".DS_Store"
        ".env"
        ".envrc"
        ".idea"
        "**/metals.sbt"
        "**/.metals/"
        ".bloop/"
        ".mise.toml"
        ".terraform.lock.hcl"
        ".tool-versions"
        ".venv"
        ".vscode"
        "__pycache__"
        "mise.toml"
        "out"
        "venv"
        ".claude/"
      ];
    };

    gh = {
      enable = true;
      settings = {
        aliases = {
          rv = "repo view --web";
          pv = "pr view --web";
          pl = "pr list --web";
        };
      };
      extensions = lib.optionals (!minimal) [
        (pkgs.buildGoModule rec {
          pname = "gh-stack";
          version = "0.0.3";
          src = pkgs.fetchFromGitHub {
            owner = "github";
            repo = "gh-stack";
            rev = "v${version}";
            hash = "sha256-CwUDoLLcEsA+dlPDLqQnBLqdtNQwDW6ghmTkyXMpM4M=";
          };
          vendorHash = "sha256-JnuqORtdW+xz8pAGAFXdjRey8jCEj+miJiyfY7gzRSU=";
          doCheck = false;
        })
      ];
    };

    k9s = {
      enable = !minimal;
      settings = {
        k9s = {
          refreshRate = 2;
          ui = {
            enableMouse = false;
            headless = false;
            logoless = true;
            crumbsless = false;
            reactive = false;
            noIcons = false;
            defaultsToFullScreen = false;
            skin = "light";
          };
        };
      };
      views = {
        # "v1/pods" = {
        #   columns = [
        #     "AGE"
        #     "NAMESPACE"
        #     "NAME"
        #     "IP"
        #     "NODE"
        #     "STATUS"
        #     "READY"
        #   ];
        # };
        "v1/nodes" = {
          sortColumn = "AGE:asc";
          columns = [
            "NAME"
            "STATUS"
            "TAINTS"
            "PODS"
            "CPU"
            "MEM"
            "%CPU"
            "%MEM"
            "CPU/A"
            "MEM/A"
            "VERSION"
            "AGE"
            "CREATION_TIME:.metadata.creationTimestamp"
            "INSTANCE_TYPE:.metadata.labels.node\\.kubernetes\\.io/instance-type"
            "NODEPOOL:.metadata.labels.karpenter\\.sh/nodepool"
            "AZ:.metadata.labels.topology\\.kubernetes\\.io/zone"
          ];
        };
      };
      skins = {
        light = {
          k9s = {
            body = {
              fgColor = "#000000";
              bgColor = "#ffffff";
              logoColor = "#268bd2";
            };
            prompt = {
              fgColor = "#000000";
              bgColor = "#ffffff";
              suggestColor = "#cb4b16";
            };
            info = {
              fgColor = "#d33682";
              sectionColor = "#000000";
            };
            dialog = {
              fgColor = "#000000";
              bgColor = "#ffffff";
              buttonFgColor = "#000000";
              buttonBgColor = "#d33682";
              buttonFocusFgColor = "white";
              buttonFocusBgColor = "#2aa198";
              labelFgColor = "#cb4b16";
              fieldFgColor = "#000000";
            };
            frame = {
              border = {
                fgColor = "#eee8d5";
                focusColor = "#000000";
              };
              menu = {
                fgColor = "#000000";
                keyColor = "#d33682";
                numKeyColor = "#d33682";
              };
              crumbs = {
                fgColor = "white";
                bgColor = "#2aa198";
                activeColor = "#b58900";
              };
              status = {
                # newColor = "#2aa198";
                newColor = "#4f4f4f";
                modifyColor = "#268bd2";
                addColor = "#859900";
                errorColor = "#dc322f";
                highlightColor = "#cb4b16";
                killColor = "#93a1a1";
                completedColor = "#93a1a1";
              };
              title = {
                fgColor = "#000000";
                bgColor = "#ffffff";
                highlightColor = "#268bd2";
                counterColor = "#d33682";
                filterColor = "#d33682";
              };
            };
            views = {
              charts = {
                bgColor = "default";
                defaultDialColors = [
                  "#268bd2"
                  "#dc322f"
                ];
                defaultChartColors = [
                  "#268bd2"
                  "#dc322f"
                ];
              };
              table = {
                fgColor = "#000000";
                bgColor = "#ffffff";
                cursorFgColor = "white";
                cursorBgColor = "#ffffff";
                markColor = "darkgoldenrod";
                header = {
                  fgColor = "#000000";
                  bgColor = "#ffffff";
                  sorterColor = "#2aa198";
                };
              };
              xray = {
                fgColor = "#000000";
                bgColor = "#ffffff";
                cursorColor = "#eee8d5";
                graphicColor = "#268bd2";
                showIcons = false;
              };
              yaml = {
                keyColor = "#d33682";
                colonColor = "#268bd2";
                valueColor = "#000000";
              };
              logs = {
                fgColor = "#000000";
                bgColor = "#ffffff";
                indicator = {
                  fgColor = "#000000";
                  bgColor = "#eee8d5";
                  toggleOnColor = "#d33682";
                  toggleOffColor = "#268bd2";
                };
              };
            };
          };
        };
      };
    };

    mise = {
      enable = !minimal;
      enableZshIntegration = true;
      globalConfig = {
        tools = {
          golang = [
            "1.24.2"
            "1.23.4"
          ];
          istioctl = "1.25.5";
          java = [
            "zulu-8.80.0.17"
          ];
          nodejs = "23.5.0";
          python = [
            "3.13.11"
            "3.12.10"
            "3.11"
            "3.10"
          ];
          ruby = "3.1.7"; # (25/11/12) 3.4.x not works
          sbt = "1.11.4";
          scala = "2.12.18";
          terraform = [
            # "1.11.4"
            # "1.12.2"
            "1.13.5"
            "1.14.3"
          ];
          databricks-cli = "1.5.0";
        };
        settings = {
          idiomatic_version_file_enable_tools = [ ];
        };
      };
    };

    nixvim = {
      enable = true;
      viAlias = true;
      withPython3 = !minimal;
      withRuby = !minimal;
      # gitsigns 등이 PATH 의 git 을 쓰도록 함 (위 programs.git 참고)
      dependencies.git.enable = lib.mkIf minimal (lib.mkForce false);

      globals = {
        mapleader = " ";
        loaded_netrw = 1;
        loaded_netrwPlugin = 1;
      };

      autoCmd = [
        {
          event = "FocusLost";
          pattern = "*";
          callback.__raw = ''
            function()
              vim.opt.guicursor = "a:hor1-Cursor/lCursor"
            end
          '';
        }
        {
          event = "FocusGained";
          pattern = "*";
          callback.__raw = ''
            function()
              vim.opt.guicursor = "n-v-c:block,i-ci-ve:ver25,r-cr:hor20,o:hor50"
            end
          '';
        }
      ];

      # 언어별 들여쓰기 (.editorconfig 가 있으면 그쪽이 우선)
      files = lib.genAttrs [ "ftplugin/c.lua" "ftplugin/cpp.lua" ] (_: {
        localOpts = {
          shiftwidth = 4;
          softtabstop = 4;
        };
      });

      colorscheme = "macvim-light";
      # colorscheme = "lunaperche";
      # colorscheme = "github_light_high_contrast";

      opts = {
        startofline = true;
        number = true;
        relativenumber = true;
        cursorline = true;
        scrolloff = 4;
        termguicolors = true;
        background = "light";
        signcolumn = "yes";
        mouse = "r";
        splitright = true;
        splitbelow = true;

        winborder = "single";

        # tab / indent (전역 fallback)
        # ftplugin(python 4, go 탭, yaml/terraform 2 등)과 .editorconfig 가
        # 항상 setlocal 로 덮으므로 해당 filetype 은 무영향.
        # tabstop 은 8 유지 -> go 등 탭 기반 파일의 렌더링 폭 보존.
        # 실효 대상: json, ts/js, lua, sh, nix, html, css, sql, toml 등
        # 런타임이 폭을 선언하지 않아 vi 기본값 8칸을 상속하던 filetype
        shiftwidth = 2;
        softtabstop = 2;
        expandtab = true;

        # search settings
        ignorecase = true;
        smartcase = true;
      };

      colorschemes = {
        # modus = {
        #   enable = true;
        #   settings = {
        #     variant = "tritanopia";
        #   };
        # };
        # base16 = {
        #   enable = true;
        #   colorscheme = "tokyo-city-light";
        #   setUpBar = false;
        #   settings = {
        #     telescope = true;
        #     telescope_borders = true;
        #   };
        # };
      };

      plugins = {
        conform-nvim = {
          enable = !minimal;
          settings = {
            formatters_by_ft = {
              terraform = [
                "terraform_fmt"
              ];
            };
            default_format_opts = {
              lsp_format = "fallback";
            };
            format_on_save = {
              lsp_format = "fallback";
            };
          };
        };
        fidget = {
          enable = !minimal;
        };
        fugitive = {
          enable = !minimal;
        };
        fzf-lua = {
          enable = true;
          keymaps = {
            "<Leader>fs" = "live_grep";
            "<Leader>fc" = "grep_cword";
            "<Leader>ff" = "files";
          }
          // lib.optionalAttrs (!minimal) {
            "<Leader>ds" = "lsp_document_symbols";
            "<Leader>ws" = "lsp_live_workspace_symbols";
            "gr" = "lsp_references";
            "gd" = "lsp_definitions";
            "gi" = "lsp_implementations";
            "gy" = "lsp_typedefs";
          };
        };
        gitblame = {
          enable = !minimal;
          settings = {
            date_format = "%Y/%m/%d";
            enabled = false;
            delay = 10;
          };
        };
        gitsigns = {
          enable = true;
        };
        lualine = {
          enable = true;
          settings = {
            options = {
              theme = {
                normal = {
                  a = {
                    fg = "#ffffff";
                    bg = "#2d3748";
                    gui = "bold";
                  };
                  b = {
                    fg = "#e2e8f0";
                    bg = "#4a5568";
                  };
                  c = {
                    fg = "#cbd5e0";
                    bg = "#1a202c";
                  };
                };
                insert = {
                  a = {
                    fg = "#1a202c";
                    bg = "#48bb78";
                    gui = "bold";
                  };
                  b = {
                    fg = "#e2e8f0";
                    bg = "#4a5568";
                  };
                  c = {
                    fg = "#cbd5e0";
                    bg = "#1a202c";
                  };
                };
                visual = {
                  a = {
                    fg = "#1a202c";
                    bg = "#ed8936";
                    gui = "bold";
                  };
                  b = {
                    fg = "#e2e8f0";
                    bg = "#4a5568";
                  };
                  c = {
                    fg = "#cbd5e0";
                    bg = "#1a202c";
                  };
                };
                replace = {
                  a = {
                    fg = "#ffffff";
                    bg = "#e53e3e";
                    gui = "bold";
                  };
                  b = {
                    fg = "#e2e8f0";
                    bg = "#4a5568";
                  };
                  c = {
                    fg = "#cbd5e0";
                    bg = "#1a202c";
                  };
                };
                command = {
                  a = {
                    fg = "#1a202c";
                    bg = "#4299e1";
                    gui = "bold";
                  };
                  b = {
                    fg = "#e2e8f0";
                    bg = "#4a5568";
                  };
                  c = {
                    fg = "#cbd5e0";
                    bg = "#1a202c";
                  };
                };
                # inactive 는 회색/흰색 계열
                inactive = {
                  a = {
                    fg = "#4a5568";
                    bg = "#f7fafc";
                  };
                  b = {
                    fg = "#718096";
                    bg = "#edf2f7";
                  };
                  c = {
                    fg = "#a0aec0";
                    bg = "#e2e8f0";
                  };
                };
              };
              globalstatus = false;
              component_separators = {
                left = "/";
                right = "/";
              };
              section_separators = {
                left = "";
                right = "";
              };
            };

            sections = {
              lualine_a = [ "mode" ];
              lualine_b = [
                "branch"
                "diff"
                "diagnostics"
              ];
              lualine_c = [
                {
                  __unkeyed-1 = "filename";
                  newfile_status = true;
                  file_status = true;
                  path = 1; # 0 = just filename, 1 = relative path, 2 = absolute path
                  # shorting_target = 150;
                }
              ];
              lualine_x = [
                "encoding"
                "filetype"
              ];
              lualine_y = [ "progress" ];
              lualine_z = [ "location" ];
            };

            inactive_sections = {
              lualine_a = [ ];
              lualine_b = [ ];
              lualine_c = [ "filename" ];
              lualine_x = [ "location" ];
              lualine_y = [ ];
              lualine_z = [ ];
            };
          };
        };

        lsp = {
          enable = !minimal;
          onAttach = ''
            client.server_capabilities.semanticTokensProvider = nil

            -- Configure diagnostic display
            vim.diagnostic.config({
              virtual_text = {
                source = "always",
                prefix = "*",
              },
            })
          '';
          servers = {
            gopls = {
              enable = true;
            };
            helm_ls = {
              enable = true;
              filetypes = [
                "yaml"
              ];
            };
            hls = {
              enable = true;
              # ghc 는 home.packages 의 ghcWithPackages 사용 (nixvim ghc 가 PATH 앞에서 가리는 것 방지)
              installGhc = false;
            };
            lua_ls = {
              enable = false;
            };
            markdown_oxide = {
              enable = true;
            };
            nil_ls = {
              enable = true;
            };
            pyright = {
              enable = true;
            };
            rust_analyzer = {
              enable = true;
              installCargo = false;
              installRustc = false;
              installRustfmt = false;
              # nixvim 은 기본적으로 자기 rust-analyzer 를 PATH 맨 앞에 붙여, devShell 이 toolchain 과 짝을 맞춰 제공하는 rust-analyzer 를 가림.
              # suffix 로 밀어 프로젝트 toolchain 이 이기게 하고, devShell 밖에서는 폴백으로 남김.
              packageFallback = true;
            };
            terraformls = {
              enable = true;
            };
            yamlls = {
              enable = false; # disable for helm
            };
            # just use idea
            metals = {
              enable = true;
              filetypes = [
                "scala"
                "sbt"
              ];
            };
          };
          keymaps = {
            lspBuf = {
              # gd = {
              #   action = "definition";
              #   desc = "Goto Definition";
              # };
              # gr = {
              #   action = "references";
              #   desc = "Goto References";
              # };
              # gD = {
              #   action = "declaration";
              #   desc = "Goto Declaration";
              # };
              # gI = {
              #   action = "implementation";
              #   desc = "Goto Implementation";
              # };
              # gT = {
              #   action = "type_definition";
              #   desc = "Type Definition";
              # };
              "<leader>cr" = {
                action = "rename";
                desc = "Rename";
              };
              # "K" = {
              #   action = "hover";
              #   desc = "Show hover information";
              # };
              # "<leader>e" = "vim.diagnostic.open_float";
              # "[d" = "vim.diagnostic.goto_prev";
              # "]d" = "vim.diagnostic.goto_next";
            };
          };
        };

        nvim-tree = {
          enable = true;
          settings = {
            sync_root_with_cwd = false;
            respect_buf_cwd = false;

            modified.enable = true;
            hijack_cursor = true;
            renderer = {
              full_name = true;
              indent_markers = {
                enable = false;
              };
              icons = {
                git_placement = "signcolumn";
                show = {
                  file = true;
                  folder = false;
                  folder_arrow = true;
                  git = true;
                };
              };
            };
            actions = {
              open_file = {
                resize_window = true;
                window_picker = {
                  enable = false;
                };
              };
            };
            view = {
              # adaptive_size = true;
              width = "13%";
              side = "left";
            };
            update_focused_file = {
              enable = true;
              update_root = false;
            };
          };
        };

        web-devicons = {
          enable = true;
        };

        treesitter = {
          enable = true;

          grammarPackages =
            with config.programs.nixvim.plugins.treesitter.package.builtGrammars;
            [
              c
              cpp
            ]
            ++ lib.optionals (!minimal) [
              bash
              lua
              make
              markdown
              # nix
              regex
              # json
              yaml
              toml
              python
              scala
              go
              # terraform # 이상함
              typescript
              rust
            ];

          settings = {
            indent = {
              enable = false; # 이상함
            };
            incremental_selection = {
              enable = true;
              keymaps = {
                init_selection = false;
                node_decremental = "grm";
                node_incremental = "grn";
                scope_incremental = "grc";
              };
            };
            highlight = {
              enable = true;
            };
          };
        };

        # treesitter-context = {
        #   enable = true;
        # };

        blink-cmp = {
          enable = !minimal;

          # nixvim이 모든 plugins.lsp.servers.* 에 blink capabilities 자동 주입
          # (setupLspCapabilities 기본 true, 명시 유지)
          setupLspCapabilities = true;

          settings = {
            # --- blink default preset 키맵 치트시트 (v1.10.2) ---
            # <C-y>            수락 (select_and_accept)
            # <CR>             개행 (수락 아님)
            # <C-n> / <C-p>    다음 / 이전 후보 이동
            # <Tab> / <S-Tab>  스니펫 tabstop 앞 / 뒤 점프
            # <C-space>        수동 트리거 / 문서 토글
            # <C-e>            취소, 메뉴 닫기
            # <C-b> / <C-f>    문서 위 / 아래 스크롤
            # <C-k>            시그니처 토글
            keymap.preset = "default";

            completion = {
              # 첫 항목 미리 선택, 확정 시에만 텍스트 삽입 (nvim-cmp 동작 유지)
              list.selection = {
                preselect = true;
                auto_insert = false;
              };
              # 항목 이동 시 LSP 문서 팝업 자동 표시
              documentation.auto_show = true;
            };

            # 함수 인자 입력 중 시그니처/파라미터 표시 (기본 off)
            signature.enabled = true;

            sources.default = [
              "lsp"
              "path"
              "snippets"
              "buffer"
            ];

            # # nixpkgs가 Rust fuzzy lib 빌드, nixvim이 target/release 링크
            # # prefer_rust: 있으면 사용, 없으면 Lua 폴백 (하드 에러 회피)
            # fuzzy.implementation = "prefer_rust";
          };
        };

      };

      extraPlugins = [
        (pkgs.vimUtils.buildVimPlugin {
          name = "vim-system-copy";
          src = pkgs.fetchFromGitHub {
            owner = "christoomey";
            repo = "vim-system-copy";
            rev = "8abd9ed21016bdc21b458c79da3b9ac0ee25c1ce";
            hash = "sha256-Z+5Kv1jzzmKSmTtswd1XIskPhmrIHTPmJ+F/gX5/TiE=";
          };
        })
        (pkgs.vimUtils.buildVimPlugin {
          name = "macvim-light";
          src = pkgs.fetchFromGitHub {
            owner = "orslow";
            repo = "macvim-light";
            rev = "95184a7fb2953019beb82b797637da1f3965ae09";
            hash = "sha256-6dsqbxMa7Y4lAmERKqzxKhNWdvrh2YwD8GpulWPgn04=";
          };
        })
        (pkgs.vimUtils.buildVimPlugin {
          name = "vim-maximizer";
          src = pkgs.fetchFromGitHub {
            owner = "szw";
            repo = "vim-maximizer";
            rev = "2e54952fe91e140a2e69f35f22131219fcd9c5f1";
            hash = "sha256-+VPcMn4NuxLRpY1nXz7APaXlRQVZD3Y7SprB/hvNKww=";
          };
        })
      ]
      ++ lib.optionals (!minimal) [
        (pkgs.vimUtils.buildVimPlugin {
          name = "github-nvim-theme";
          src = pkgs.fetchFromGitHub {
            owner = "projekt0n";
            repo = "github-nvim-theme";
            rev = "c106c9472154d6b2c74b74565616b877ae8ed31d";
            hash = "sha256-/A4hkKTzjzeoR1SuwwklraAyI8oMkhxrwBBV9xb59PA=";
          };
        })
        (pkgs.vimUtils.buildVimPlugin {
          name = "claude-shuttle";
          src = pkgs.fetchFromGitHub {
            owner = "orslow";
            repo = "claude-shuttle";
            rev = "f18628f61adaef62346256e515ae4f666432aee0";
            hash = "sha256-PsMU9e1iG0QJ5bsJPUQMpby4X8KToCa+DXXFI6BrOhg=";
          };
        })
        (pkgs.vimUtils.buildVimPlugin {
          name = "shirotelin";
          src = pkgs.fetchFromGitHub {
            owner = "yasukotelin";
            repo = "shirotelin";
            rev = "c486f6f1c88acb585859b8d96dd68eafeb14bbd3";
            hash = "sha256-LkMJNIjkpOV4kBnn4XOzipA9DMtaYYwLpL5zcYK2LgE=";
          };
        })
      ];

      keymaps = [
        {
          action = "<cmd>nohlsearch<cr>";
          key = "<leader><leader>";
        }
        # file path copy
        {
          action = "<cmd>let @+ = expand('%')<cr>";
          key = "<leader>py";
        }
        # nvim-tree
        {
          action = "<cmd>NvimTreeToggle<cr>";
          key = "<leader>et";
        }
        {
          action = "<cmd>NvimTreeFocus<cr>";
          key = "<leader>ef";
        }

        # vim-maximizer
        {
          action = "<cmd>MaximizerToggle<cr>";
          key = "<leader>z";
        }

        # Alt+Enter를 일반 Enter로 매핑 (insert 모드)
        {
          mode = "i";
          action = "<CR>";
          key = "<M-CR>";
        }
      ]
      ++ lib.optionals (!minimal) [
        #blame
        {
          action = "<cmd>Git blame<cr>";
          key = "<leader>gbl";
        }
        # gitblame
        {
          action = "<cmd>GitBlameToggle<cr>";
          key = "<leader>blt";
        }
        {
          action = "<cmd>GitBlameOpenCommitURL<cr>";
          key = "<leader>bloc";
        }
        {
          action = "<cmd>GitBlameOpenFileURL<cr>";
          key = "<leader>blof";
        }
      ];
    };

    poetry = {
      enable = !minimal;
      settings = {
        virtualenvs.create = true;
        virtualenvs.in-project = true;
      };
    };

    ripgrep = {
      enable = true;
    };

    tmux = {
      enable = true;
      package = pkgs-unstable.tmux;
      clock24 = true;
      # prefix C-s 저장, prefix C-r 복원 (~/.tmux/resurrect)
      plugins = [ pkgs.tmuxPlugins.resurrect ];
      extraConfig = ''
        set -gu default-command
        set -g default-shell "$SHELL"

        # command by q
        unbind C-b
        set-option -g prefix C-q

        set -g mouse off

        setw -g mode-keys vi

        # open window in home
        bind c new-window -a -t '{end}' -c '#{HOME}'

        # renumber windows when one is closed
        set -g renumber-windows on

        # open panel with current path
        bind '%' split-window -h -c "#{pane_current_path}"
        bind '"' split-window -v -c "#{pane_current_path}"

        # open in home
        # set -g default-command "$SHELL"

        # set -g default-terminal screen-256color
        # set -g status-keys vi
        # setw -g mode-keys vi

        # set -g mouse-select-pane on
        # set -g mouse-resize-pane on

        # window swap off
        unbind C-o
        bind-key C-h select-pane -L
        bind-key C-l select-pane -R
        bind-key C-k select-pane -U
        bind-key C-j select-pane -D

        # copy-mode(for scrolling to me) re-mapping
        bind-key C-u copy-mode

        # v to visual, y to yank
        bind-key -T copy-mode-vi v send-keys -X begin-selection
        bind-key -T copy-mode-vi y send-keys -X copy-selection # -and-cancel
        bind-key -T copy-mode-vi Enter send-keys -X copy-selection # -and-cancel

        # vim escape time?
        set -sg escape-time 0

        # 256 color for p10k
        set -g default-terminal "screen-256color"

        # border colors
        set -g pane-border-style fg=colour250
        set -g pane-active-border-style fg=colour92,bold

        set -g pane-border-status top
        set -g pane-border-format "#{?pane_active,#[reverse] #{pane_index}: #{pane_current_command} #[noreverse], #{pane_index}: #{pane_current_command} }"

        set -g pane-border-lines heavy
        set -g pane-border-indicators both

        set-option -g history-limit 1000000

        # # active pane
        # set -g window-active-style 'fg=terminal,bg=terminal'
        # set -g window-style 'fg=terminal,bg=colour15' # white background
        # 
        # set-window-option -g window-status-current-style bg=white

        set-window-option -g window-status-current-style bg=gray

        # cursor style
        set -g cursor-style block
        set -g focus-events on
      '';
    };

    zoxide = {
      enable = true;
      enableZshIntegration = true;
    };

    zsh = {
      enable = true;
      enableCompletion = true;
      # EDITOR 에 vi 가 들어 있으면(nvim) zsh 가 vi 모드로 시작함 -> emacs 키맵 고정
      # (nix-darwin 은 /etc/zshrc 에서 이미 bindkey -e 를 실행)
      defaultKeymap = "emacs";
      shellAliases = {
        l = "ls -lah";
        ll = "ls -lh";
        va = ". .venv/bin/activate";
        rgh = "rg --hidden";
        cl = "claude";
      }
      // lib.optionalAttrs (!minimal) {
        k = "kubectl";
        k9s = "k9s --readonly=true";
        k9sw = "k9s --readonly=false";
        kx = "kubectx";
        ks = "kubens";
        tf = "AWS_PROFILE=saml terraform";
      };
      history = {
        ignoreDups = false;
        size = 100000;
        save = 100000;
        # 26.05에서 평문 기록으로 바뀌며 기존 타임스탬프까지 유실되는 문제 방지
        extended = true;
        # path = "${config.xdg.dataHome}/zsh/history";
      };
      initContent = lib.mkMerge [
        # nix-darwin 이 없으면 PATH 설정을 nix 설치 프로그램이 수정한 /etc/zshrc 에만 의존함.
        # macOS 업데이트 등으로 그 줄이 사라져도 동작하도록 직접 추가
        (lib.mkIf minimal (
          lib.mkBefore ''
            if [ -e /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ]; then
              . /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
            fi
            # path_helper(/etc/zprofile) 가 시스템 경로를 앞으로 옮기면 vi, zsh 등이 /usr/bin 것으로 실행됨
            # -> 없거나 /usr/bin 보다 뒤에 있으면 맨 앞으로 이동
            for p in /nix/var/nix/profiles/default/bin "${config.home.profileDirectory}/bin"; do
              if (( ! ''${path[(Ie)$p]} || ''${path[(Ie)$p]} > ''${path[(Ie)/usr/bin]} )); then
                path=("$p" ''${path:#$p})
              fi
            done
            unset p
          ''
        ))
        (
          ''
            # case insensitve
            zstyle ''\':completion:*''\' matcher-list ''\'''\' ''\'m:{a-zA-Z}={A-Za-z}''\' ''\'r:|=*''\' ''\'l:|=* r:|=*''\'
            autoload -Uz compinit && compinit

            # bash style word selection
            autoload -U select-word-style
            select-word-style bash

            export EDITOR=nvim
            export VISUAL=nvim

            # nix-shell 이 TMPDIR 을 길게 바꿔 unix 소켓 경로가 macOS 한계(104B) 초과
            # -> nvim serverstart 실패(EINVAL). 짧은 런타임 디렉터리 고정
            export XDG_RUNTIME_DIR="/tmp/xdg-$UID"
            [ -d "$XDG_RUNTIME_DIR" ] || mkdir -m 700 -p "$XDG_RUNTIME_DIR"

            # fn+delete
            bindkey "\e[3~" delete-char

            # ctrl+b: 한 단어 뒤로 이동
            bindkey '^B' backward-word

            # XXX. tokens
            if [ -f ~/.github_token ]; then
                export GH_TOKEN=$(cat ~/.github_token)
            fi
            # if [ -f ~/.anthropic_api_key ]; then
            #     export ANTHROPIC_API_KEY=$(cat ~/.anthropic_api_key)
            # fi
          ''
          + lib.optionalString (!minimal) ''

            # XXX. k9s
            export K9S_CONFIG_DIR=~/.config/k9s
            export RUNEWIDTH_EASTASIAN=0

            ### DEVSISTERS ###
            ## Vault sign
            sign () {
                KEY_PATH="$HOME/.ssh/id_ed25519"
                PUBKEY_PATH="$KEY_PATH.pub"
                CERT_PATH=$KEY_PATH-cert.pub
                vault write -field=signed_key ssh-client-signer/sign/developer valid_principals=ubuntu,ec2-user,core,openvpnas,admin,devadmin,devsisters-spark public_key=- ttl=''${1:-36000} < "$PUBKEY_PATH" > "$CERT_PATH"
                chmod 600 "$CERT_PATH"
            }

            ## Easy, handy login command on Devsisters
            function lg() {
                echo "Vault"
                vault login -method=oidc
                echo "AWS"
                saml2aws login --force --session-duration=43200
                sign
            }

            export VAULT_ADDR=https://vault.devsisters.cloud

            export GOPRIVATE="github.com/devsisters"

            alias gbecloregon="AWS_PROFILE=gb AWS_REGION=us-west-2 ecl"
            alias gbecl="AWS_PROFILE=gb ecl"
            alias eclclone="AWS_PROFILE=pub-clone ecl"
            alias eclkakao="AWS_PROFILE=saml AWS_REGION=ap-northeast-1 ecl"
          ''
        )
      ];

      plugins = [
        {
          name = "powerlevel10k-config";
          src = ./scripts;
          file = "p10k.zsh";
        }
        {
          name = "powerlevel10k";
          src = pkgs.zsh-powerlevel10k;
          file = "share/zsh-powerlevel10k/powerlevel10k.zsh-theme";
        }
      ];
    };

    home-manager = {
      # CLI 가 nix 패키지를 따로 끌고 옴 -> minimal 호스트는 flake 의 activationPackage 로 적용
      enable = !minimal;
    };
  };
}
