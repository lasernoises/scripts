#!/usr/bin/env nu

use std assert
use secrets.nu

let folders = {
  purpur: [
    purpur/projects
  ]
  private: [
    Projects
    clones
  ]
}

let env_vars = {
  purpur: {
    PURPUR_OUTLINE_API_KEY: $secrets.PURPUR_OUTLINE_API_KEY,
  },
  private: {
    ANTHROPIC_API_KEY: $secrets.ANTHROPIC_API_KEY,
    OPENROUTER_API_KEY: $secrets.OPENROUTER_API_KEY,
    RETRODIFFUSION_API_KEY: $secrets.RETRODIFFUSION_API_KEY,
  }
}

def "main update" [] {
  rm --recursive ($env.FILE_PWD)/assets/rootfs
  mkdir ($env.FILE_PWD)/assets/rootfs/bin

  (gh 
    --repo tontinton/maki release download
    --pattern maki-v*-x86_64-unknown-linux-musl.tar.gz
    --output ($env.FILE_PWD)/assets/maki.tar.gz
    --clobber)

  (tar
    --directory ($env.FILE_PWD)/assets/rootfs/bin
    --wildcards --gzip --extract 'maki'
    --file ($env.FILE_PWD)/assets/maki.tar.gz)
}

def "main run" [--pass-env: string] {
  let path = pwd
  let home = $nu.home-dir

  mut bucket: oneof<string,nothing> = null;

  for entry in ($folders | items {|k, v| $v | each {|path| {bucket: $k, path: $path}}} | flatten) {
    if (($path | path expand) + '/' | str starts-with ($home)/($entry.path)) {
      $bucket = $entry.bucket
      break;
    }
  }

  assert ($bucket != null)

  let tmpdir = mktemp --tmpdir --directory agent.XXXXXXXXXX
  let runtime_dir = mktemp --tmpdir --directory agent.runtime.XXXXXXXXXX

  (mkdir
    ($home)/.config/agent/($bucket)/maki
    ($home)/.cache/agent/($bucket)/maki
    ($home)/.local/state/agent/($bucket)/maki
    ($home)/.local/logs/agent/($bucket)/maki
    ($home)/.local/share/agent/($bucket)/maki
    ($home)/.local/state/agent/($bucket)/workspaces
  )

  (podman run
    --rm
    --interactive
    --tty
    --runtime krun
    --annotation krun.cpus=4
    --annotation krun.ram_mib=8192
    --userns=keep-id:uid=(id --user),gid=(id --group)
    --volume ($home)/.config/agent/($bucket)/maki:($home)/.config/maki
    --volume ($home)/.local/state/agent/($bucket)/maki:($home)/.local/state/maki
    --volume ($home)/.config/agent/jj:/home/flo/.config/jj:ro
    --volume ($home)/.cache/agent/($bucket)/maki:($home)/.cache/maki
    --volume ($home)/.local/share/agent/($bucket)/maki:($home)/.local/share/maki
    --volume ($home)/.local/logs/agent/($bucket)/maki:($home)/.local/logs/maki
    --volume ($home)/.local/state/agent/($bucket)/workspaces:($home)/.local/state/agent/($bucket)/workspaces
    --volume ($home)/.rustup:($home)/.rustup:ro
    --volume ($home)/.cargo:($home)/.cargo
    --volume ($home)/.local/share/pnpm/store:($home)/.local/share/pnpm/store
    --volume ($home)/.config/pnpm:($home)/.config/pnpm:ro
    --volume ($home)/.cache/fontconfig:($home)/.cache/fontconfig
    --volume ($runtime_dir):/run/user/(id --user)
    --volume /nix/store:/nix/store:ro
    --volume /run/current-system:/run/current-system:ro
    --volume /bin/sh:/bin/sh:ro
    --volume ($env.FILE_PWD)/assets/agent/doppler:/bin/doppler:ro
    --volume /usr/bin/env:/usr/bin/env:ro
    --volume /etc/passwd:/etc/passwd:ro
    --volume /etc/group:/etc/group:ro
    --volume /etc/nsswitch.conf:/etc/nsswitch.conf:ro
    --volume /etc/ssl/certs:/etc/ssl/certs:ro
    --volume /etc/static/ssl/certs:/etc/static/ssl/certs:ro
    --volume /etc/fonts:/etc/fonts:ro
    --volume /etc/static/fonts:/etc/static/fonts:ro
    --volume ($tmpdir):/tmp
    ...($folders | get $bucket | each {|path| [--volume ($home)/($path):($home)/($path)]} | flatten)
    --env SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt
    --env NIX_SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt
    # TODO: Share pnpm store locks
    --env XDG_RUNTIME_DIR=/run/user/(id --user)
    ...($env_vars | get $bucket | items {|key, value| [--env ($key)=($value)]} | flatten)
    ...(if $pass_env != null {
      $pass_env | split row ',' | each {|key| [--env ($key)=($env | get $key)]} | flatten
    } else { [] })
    --workdir $path
    --user (id --user):(id --group)
    --env PATH=/bin:/run/current-system/sw/bin
    --env HOME=/home/flo
    --read-only
    --rootfs ($env.FILE_PWD)/assets/rootfs
    maki
  )

  rm --recursive $tmpdir
  rm --recursive $runtime_dir
}

def "main" [] {
  help main
}
