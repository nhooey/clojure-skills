{
  description = "clojure-skills: Coding agent skills for writing Clojure, as a Nix flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
    systems.url = "github:nix-systems/default";
    # `agent-skills-nix` is the builder library, not a skill — it turns skill
    # directories into installable flakes and aggregates them.
    agent-skills-nix = {
      url = "github:nhooey/agent-skills-nix";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        systems.follows = "systems";
        flake-parts.follows = "flake-parts";
        treefmt-nix.follows = "treefmt-nix";
        devshell.follows = "devshell";
      };
    };
    devshell = {
      url = "github:numtide/devshell";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    document-skills = {
      url = "github:nhooey/document-skills";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        systems.follows = "systems";
        flake-parts.follows = "flake-parts";
        treefmt-nix.follows = "treefmt-nix";
        agent-skills-nix.follows = "agent-skills-nix";
      };
    };
    # The `skill-citations` tool and the `citations-<skill>` checks.
    skill-authoring-skills = {
      url = "github:nhooey/skill-authoring-skills";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        systems.follows = "systems";
        flake-parts.follows = "flake-parts";
        treefmt-nix.follows = "treefmt-nix";
        agent-skill-flake.follows = "agent-skills-nix";
      };
    };
    # Declared explicitly even though `agent-skills-nix` already pulls in
    # `treefmt-nix` transitively: this flake owns its formatter toolchain
    # rather than borrowing a dependency's. The consumers above `follows` this
    # input so the whole tree resolves to one version.
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      nixpkgs,
      flake-parts,
      agent-skills-nix,
      ...
    }@inputs:
    let
      # The skills this repo outputs: every skill under ./skills built into
      # per-skill packages plus the base install/preview apps. Project AI skills
      # for contributors are declared separately in `.agents/skills.yaml`.
      base = agent-skills-nix.lib.mkAllSkillsFlake {
        inherit nixpkgs;
        source = import ./source.nix;
        skillsDir = ./skills;
        packagePrefix = "agent-skill-";
        # Ship the reference pages a SKILL.md links beside it (examples.md,
        # commands.md, ...); by default only SKILL.md, references/ and
        # scripts/ are installed. Lower-case names only, so a skill's
        # README.md stays in the repo for people instead of being installed.
        extraFiles = [ "[a-z]*.md" ];
        extraDirs = [
          "harness"
          "model-tiers"
        ];
        # Name the aggregate by owner+topic (agent-skills-nhooey-clojure-all)
        # rather than the owner-wide `agent-skills-nhooey-all`. The owner-wide
        # key would collide across all repos this owner publishes under
        # agent-skills-nixpkgs / nur-packages' last-write-wins `//` merge; the
        # owner+topic name is resolvable and unique, mirroring git-skills's
        # `agent-skills-nhooey-git-all`. The aggregate carries the home-manager
        # `isFlakeSkillsEnv` passthru itself, so `default` is directly
        # installable.
        name = "agent-skills-nhooey-clojure-all";
      };
    in
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = import inputs.systems;
      imports = [
        inputs.devshell.flakeModule
        inputs.treefmt-nix.flakeModule
      ];

      perSystem =
        { system, pkgs, ... }:
        let
          # The skill linter, a dev shell command and the `skill-lint` check.
          skill-lint = pkgs.writeShellApplication {
            name = "skill-lint";
            runtimeInputs = with pkgs; [
              coreutils
              findutils
              gawk
              gnugrep
              gnused
              yq-go
            ];
            text = builtins.readFile ./checks/skill-lint.sh;
          };
        in
        {
          packages = base.packages.${system};

          apps = base.apps.${system} // {
            inherit (inputs.skill-authoring-skills.apps.${system}) skill-citations;
          };

          # `verify` for every skill with a citations.lock.json, a build of
          # every package so `nix flake check` fails when one breaks, a lint
          # of each skill's frontmatter and links, the lint's own tests, and a
          # run of each "Your preferences" command line through a symlinked
          # skill folder.
          checks =
            inputs.skill-authoring-skills.lib.citationChecks {
              inherit pkgs;
              root = ./.;
            }
            // removeAttrs base.packages.${system} [ "default" ]
            // {
              skill-lint = pkgs.runCommand "skill-lint" { } ''
                ${pkgs.lib.getExe skill-lint} ${./skills}
                touch $out
              '';
              skill-lint-test = pkgs.runCommand "skill-lint-test" { } ''
                ${pkgs.bash}/bin/bash ${./checks/skill-lint-test.sh} ${pkgs.lib.getExe skill-lint}
                touch $out
              '';
              preferences-section-test = pkgs.runCommand "preferences-section-test" { } ''
                ${pkgs.bash}/bin/bash ${./checks/preferences-section-test.sh} ${./skills}
                touch $out
              '';
            };

          devshells.default = {
            name = "clojure-skills";
            motd = ''
              {bold}{14}🚀 Entering clojure-skills dev shell{reset}
              Run {bold}menu{reset} to list available commands.
            '';
            devshell.startup.skills-nudge.text = builtins.readFile ./nix/skills-nudge.sh;
            commands = [
              # ci
              {
                category = "ci";
                name = "check";
                help = "run nix flake check";
                command = "nix flake check";
              }

              # dev
              {
                category = "dev";
                name = "fmt";
                help = "format the tree with treefmt";
                command = "nix fmt";
              }

              # maintenance
              {
                category = "maintenance";
                name = "update-flake";
                help = "update flake inputs";
                command = "nix flake update";
              }

              # skills
              {
                category = "skills";
                name = "skill-citations";
                help = "lock, verify or drift-check a skill's upstream citations";
                package = inputs.skill-authoring-skills.packages.${system}.skill-citations;
              }
              {
                category = "skills";
                name = "skill-lint";
                help = "lint each skill's frontmatter and links (default dir: skills)";
                package = skill-lint;
              }
            ];
          };

          # `nix fmt` runs nixfmt over `.nix` and prettier over `.md` / `.yaml`;
          # the module also surfaces a `checks.${system}.treefmt` so `nix flake
          # check` fails on any unformatted file. prettier's includes are pinned
          # to markdown and YAML so it leaves `evals.json` (and any future JSON)
          # alone — add formatters here as other tracked file types arrive.
          treefmt = {
            projectRootFile = "flake.nix";
            programs.nixfmt.enable = true;
            programs.prettier.enable = true;
            settings.formatter.prettier.includes = [
              "*.md"
              "*.yaml"
              "*.yml"
            ];
            settings.formatter.markdown-sentence-per-line = {
              command = pkgs.lib.getExe inputs.document-skills.packages.${system}.markdown-sentence-per-line;
              includes = [ "*.md" ];
            };
          };
        };
    };
}
