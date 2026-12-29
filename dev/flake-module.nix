{
  inputs,
  self,
  ...
}:
{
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
        runtimeInputs = [
          pkgs.coreutils
          pkgs.findutils
          pkgs.gawk
          pkgs.gnugrep
          pkgs.gnused
          pkgs.yq-go
        ];
        text = builtins.readFile ../scripts/skill-lint.sh;
      };
    in
    {
      # A build of every package so `nix flake check` fails when one breaks,
      # a lint of each skill's frontmatter and links, the lint's own tests,
      # a run of each "Your preferences" command line through a symlinked
      # skill folder, and lockfile / manifest / public-leak checks from
      # `agent-skills-nix`.
      checks = removeAttrs self.packages.${system} [ "default" ] // {
        skill-lint = pkgs.runCommand "skill-lint" { } ''
          ${pkgs.lib.getExe skill-lint} ${../skills}
          touch $out
        '';
        skill-lint-test = pkgs.runCommand "skill-lint-test" { } ''
          ${pkgs.bash}/bin/bash ${../tests/skill-lint-test.sh} ${pkgs.lib.getExe skill-lint}
          touch $out
        '';
        preferences-section-test = pkgs.runCommand "preferences-section-test" { } ''
          ${pkgs.bash}/bin/bash ${../tests/preferences-section-test.sh} ${../skills}
          touch $out
        '';
        skill-lock = inputs.agent-skills-nix.lib.mkSkillLockCheck {
          inherit pkgs;
          name = "skill-lock";
          lockFile = ../flake.lock;
        };
        dev-skill-lock = inputs.agent-skills-nix.lib.mkSkillLockCheck {
          inherit pkgs;
          name = "dev-skill-lock";
          lockFile = ./flake.lock;
        };
        skills-manifest = inputs.agent-skills-nix.lib.mkSkillsManifestCheck {
          inherit pkgs;
          manifestFile = ../.agents/skills.yaml;
        };
        public-leak = inputs.agent-skills-nix.lib.mkPublicLeakCheck {
          inherit pkgs;
          paths = [
            ../skills
            ../README.md
            ../AGENTS.md
          ];
        };
      };

      devshells.default = {
        devshell = {
          name = "clojure-skills";
          motd = ''
            {bold}{14}🚀 Entering clojure-skills dev shell{reset}
            Run {bold}menu{reset} to list available commands.
          '';
          startup.skills-hint.text = inputs.agent-skills-nix.lib.devShellSkillsHint;
        };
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
            name = "skill-lint";
            help = "lint each skill's frontmatter and links (default dir: skills)";
            package = skill-lint;
          }
        ];
      };

      # `nix fmt` runs nixfmt over `.nix`, shfmt over `.sh`, yamlfmt over
      # `.yaml` / `.yml`, and markdown-sentence-per-line over `.md`; the
      # module also surfaces a `checks.${system}.treefmt` so `nix flake
      # check` fails on any unformatted file.
      treefmt = {
        projectRootFile = "flake.nix";
        programs = {
          nixfmt.enable = true;
          shfmt.enable = true;
          yamlfmt.enable = true;
        };
        settings.formatter.markdown-sentence-per-line = {
          command = pkgs.lib.getExe inputs.document-skills.packages.${system}.markdown-sentence-per-line;
          includes = [ "*.md" ];
        };
      };
    };
}
