#!/bin/sh

nix flake update

doas nixos-rebuild switch --flake .#"$(hostname -s)"
