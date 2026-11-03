#!/usr/bin/env nu

use std assert
use secrets.nu

def run_agent [path: string, other_dirs: list<string>] {
  let relative_path = $path | path relative-to $nu.home-dir

  # This will blow up in our face if we ever allow running agents in arbirary directories because of
  # nesting.
  mkdir ($nu.home-dir)/.local/state/agent/($relative_path)/.local/state/maki
  mkdir ($nu.home-dir)/.local/state/agent/($relative_path)/.config/jj

  (docker run
    --rm
    --interactive
    --tty
    --volume ($nu.home-dir)/.config/maki:/home/flo/.config/maki
    --volume ($nu.home-dir)/.cache/maki:/home/flo/.cache/maki
    --volume ($nu.home-dir)/.local/state/agent/($relative_path)/.config/jj:/home/flo/.config/jj
    --volume ($nu.home-dir)/.config/agent/jj:/home/flo/.config/jj/config.toml
    --volume ($nu.home-dir)/.local/state/agent/($relative_path)/.local/state/maki:/home/flo/.local/state/maki
    --volume ($nu.home-dir)/.local/state/maki/auth:/home/flo/.local/state/maki/auth
    ...($other_dirs | each --flatten {|dir|
      let dir = $dir | path expand --strict
      [--volume ($dir):($dir)]
    })
    --volume ($path):($path)
    --env ANTHROPIC_API_KEY=($secrets.ANTHROPIC_API_KEY)
    --env OPENROUTER_API_KEY=($secrets.OPENROUTER_API_KEY)
    --env PURPUR_OUTLINE_API_KEY=($secrets.PURPUR_OUTLINE_API_KEY)
    --env RETRODIFFUSION_API_KEY=($secrets.RETRODIFFUSION_API_KEY)
    --workdir $path
    --user (id --user):(id --group)
    localhost/t3code)
}

def "main update" [--cache] {
  open --raw ($env.FILE_PWD + '/assets/Dockerfile.t3code')
    | docker build --pull ...(if $cache {[]} else {[--no-cache]}) --tag localhost/t3code -
}

def check_path [path: string] {
  let parent_dir = $path | path parse | get parent

  assert (
    ($parent_dir | str starts-with $'($nu.home-dir)/Projects') or
    ($parent_dir | str starts-with $'($nu.home-dir)/clones') or
    ($parent_dir | str starts-with $'($nu.home-dir)/purpur/projects')
  )
}

def "main run" [...other_dirs: string] {
  let pwd = pwd

  check_path $pwd

  let other_dirs = $other_dirs | each {|dir|
    let dir = $dir | path expand --strict
    check_path $dir
    $dir
  }

  # print $with

  run_agent (pwd) $other_dirs
}

def "main" [] {
  help main
}
