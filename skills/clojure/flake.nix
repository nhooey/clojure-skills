{
  description = "clojure: Coding-agent skill — functional core, idiomatic style, and REPL-first workflow for Clojure, ClojureScript, and Babashka";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    agent-skills-nix = {
      url = "github:nhooey/agent-skills-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { nixpkgs, agent-skills-nix, ... }:
    agent-skills-nix.lib.mkSkillFlake {
      inherit nixpkgs;
      source = import ../../source.nix;
      skillName = "clojure";
      src = ./.;
      extraDirs = [
        "harness"
        "model-tiers"
      ];
    };
}
