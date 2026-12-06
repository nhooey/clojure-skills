{
  description = "clojure-skills: Coding agent skills for writing Clojure, as a Nix flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    systems.url = "github:nix-systems/default";
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
    # Declared explicitly even though `agent-skills-nix` already pulls in
    # `treefmt-nix` transitively: this flake owns its formatter toolchain
    # rather than borrowing a dependency's. The consumer below `follows` this
    # input so the whole tree resolves to one version.
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # `agent-skills-nix` is the builder library, not a skill — it turns skill
    # directories into installable flakes and aggregates them, and exports the
    # `flakeModules.devshellSkills` flake-parts module that wires the dev shell
    # below (motd + install-skills startup + the ci/dev/maintenance command
    # trio + the reap-skills/update-skills-devshell pair). That module bundles
    # numtide/devshell, so this flake needs no `devshell` input of its own. It
    # carries zero skill inputs, so keeping it here does not drag the skill mesh
    # into the root lock; the dev-shell skill sources live only in the
    # `skills-devshell/` sub-flake's lock and are invoked at RUNTIME.
    agent-skills-nix = {
      url = "github:nhooey/agent-skills-nix";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        treefmt-nix.follows = "treefmt-nix";
      };
    };
    # The `skill-citations` tool and the `citations-<skill>` checks.
    skill-authoring-skills = {
      url = "github:nhooey/skill-authoring-skills";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    document-skills = {
      url = "github:nhooey/document-skills";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        treefmt-nix.follows = "treefmt-nix";
        agent-skills-nix.follows = "agent-skills-nix";
      };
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
      # per-skill packages plus the base install/preview apps. The dev-shell
      # skill set is NOT an output here — it lives in the `skills-devshell/`
      # sub-flake and is invoked at runtime by the dev shell below.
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
        # Bundles numtide/devshell + the whole dev-shell skills convention
        # (motd, install-skills startup, the ci/dev/maintenance command trio,
        # and the reap-skills/update-skills-devshell pair). Configured via the
        # `agent-skills-nix.devshellSkills` options block below. The dev-shell
        # skill set (agent-skills-nixpkgs' `skill-collections` family combination, with
        # no additions) is defined in the runtime
        # `skills-devshell/` sub-flake and invoked at RUNTIME, never as a root
        # input, so this repo keeps zero skill inputs in its own lock.
        inputs.agent-skills-nix.flakeModules.devshellSkills
        inputs.treefmt-nix.flakeModule
      ];

      # A custom banner: passing `motd` here overrides the module's generated
      # one.
      agent-skills-nix.devshellSkills = {
        name = "clojure-skills";
        motd = ''
          {bold}{14}🚀 Entering clojure-skills dev shell{reset}
          Run {bold}menu{reset} to list available commands.
        '';
      };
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

          devshells.default.commands = [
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

          # The devshellSkills module (imported above) supplies this devShell's
          # name, motd, the install-skills startup that reconciles the runtime
          # `skills-devshell/` sub-flake at project scope, the ci/dev/maintenance
          # command trio (check / fmt / update-flake), and the skills commands
          # (reap-skills / reconcile-skills / update-skills-devshell). The
          # `devshells.default.commands` block above adds this repo's own
          # commands, `skill-citations` and `skill-lint`.
        };
    };
}
