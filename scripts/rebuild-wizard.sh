#!/usr/bin/env bash
set -euo pipefail

mount_dir=/mnt/nix-scratch
build_dir=$mount_dir/build
daemon=nix-daemon.service
drop_in=/run/systemd/system/$daemon.d/90-fortyflake-usb-build.conf
uuid_file=/run/fortyflake-nix-scratch.uuid
command_name=rebuild-wizard
supported_formats='ext4, Btrfs, XFS, or F2FS'

die() {
  printf '%s: %s\n' "$command_name" "$*" >&2
  exit 1
}

usage() {
  cat <<'EOF'
Usage: rebuild-wizard [list | status | enable [DEVICE] | disable]

  No arguments     Walk through a rebuild and choose where Nix builds
  list             Show USB partitions and their filesystems
  status           Show the scratch mount and available space
  enable [DEVICE]  Choose a partition, or pass one such as /dev/sda1
  disable          Restore the daemon's normal scratch location and unmount

Mounting and restarting the daemon require sudo. Finish active Nix jobs first.
EOF
}

usb_partitions() {
  local disk transport device type filesystem found
  while read -r disk transport; do
    [[ $transport == usb ]] || continue
    found=false
    while read -r device type filesystem; do
      if [[ $type == part || ( $type == disk && -n $filesystem ) ]]; then
        printf '%s\n' "$device"
        found=true
      fi
    done < <(lsblk -nrpo PATH,TYPE,FSTYPE -- "$disk")
    if [[ $found == false ]]; then
      printf '%s\n' "$disk"
    fi
  done < <(lsblk -dnpo PATH,TRAN)
}

select_partition() {
  local device description
  local -a devices=() labels=()
  mapfile -t devices < <(usb_partitions)
  (("${#devices[@]}" > 0)) || die 'No USB storage device was found.'
  for device in "${devices[@]}"; do
    description=$(lsblk -dno PATH,SIZE,LABEL,FSTYPE,MOUNTPOINT -- "$device")
    labels+=("$description")
  done
  PS3='Choose the scratch partition (Ctrl+D to cancel): '
  select description in "${labels[@]}"; do
    if [[ -n $description ]]; then
      read -r device _ <<< "$description"
      printf '%s\n' "$device"
      return
    fi
    printf 'Choose a number shown in the list.\n' >&2
  done
  return 0
}

validate_partition() {
  local device=$1 filesystem
  usb_partitions | grep -Fx -- "$device" >/dev/null ||
    die "$device is not a selectable USB device. Run list to see available devices."
  filesystem=$(lsblk -dnro FSTYPE -- "$device")
  case "$filesystem" in
    ext4|btrfs|xfs|f2fs) ;;
    *) die "$device uses ${filesystem:-no detected filesystem}. Choose $supported_formats. This command does not format drives." ;;
  esac
  [[ -z $(lsblk -dnro MOUNTPOINTS -- "$device") ]] ||
    die "$device is already mounted. Unmount it in your file manager and try again."
  printf '%s\n' "$filesystem"
}

daemon_config() {
  cat <<EOF
[Unit]
ConditionPathIsMountPoint=$mount_dir

[Service]
Environment="NIX_CONFIG=build-dir = $build_dir"
EOF
}

scratch_configured() {
  [[ -f $drop_in ]] && cmp -s "$drop_in" <(daemon_config)
}

usb_scratch_ready() {
  scratch_configured && mountpoint -q "$mount_dir" &&
    systemctl is-active --quiet "$daemon" 2>/dev/null &&
    systemctl show "$daemon" -p Environment --value 2>/dev/null |
      grep -F -- "NIX_CONFIG=build-dir = $build_dir" >/dev/null
}

require_system_daemon() {
  command -v systemctl >/dev/null ||
    die 'A systemd-managed Nix daemon is required to configure build scratch.'
  [[ $(systemctl show "$daemon" -p LoadState --value) == loaded ]] ||
    die 'The systemd service nix-daemon.service is unavailable.'
}

require_idle_daemon() {
  local pid
  pid=$(systemctl show "$daemon" -p MainPID --value)
  if [[ $pid != 0 ]] && pgrep -P "$pid" -x nix-daemon >/dev/null; then
    die 'The daemon has active clients. Finish the current Nix jobs and try again.'
  fi
}

private_directory() {
  local directory=$1 owner mode
  [[ -d $directory && ! -L $directory ]] || return 1
  read -r owner mode < <(stat -c '%u %a' -- "$directory")
  [[ $owner == 0 ]] && (( (8#$mode & 0022) == 0 ))
}

restart_daemon() {
  systemctl daemon-reload &&
    systemctl restart "$daemon" &&
    systemctl is-active --quiet "$daemon"
}

show_status() {
  local source label store_free usb_free
  if usb_scratch_ready; then
    printf 'Temporary build files are going to the USB drive.\n'
  elif scratch_configured; then
    printf 'USB scratch is set up, but the drive or Nix service is unavailable.\n'
  else
    printf 'Nix is using its usual location for temporary build files.\n'
  fi

  read -r store_free < <(df -h --output=avail -- /nix/store | tail -n 1)
  printf 'Space for downloads and finished packages (/nix/store): %s free.\n' "$store_free"
  if source=$(findmnt -n -o SOURCE --mountpoint "$mount_dir"); then
    label=$(findmnt -n -o LABEL --mountpoint "$mount_dir") || label=
    read -r usb_free < <(df -h --output=avail -- "$mount_dir" | tail -n 1)
    printf 'USB scratch drive: %s, %s free.\n' "${label:-$source}" "$usb_free"
  else
    printf 'No drive is mounted for USB scratch.\n'
  fi
}

enable_scratch() {
  local device=$1 filesystem uuid uuid_device probe_dir
  [[ ! -e $drop_in && ! -e $uuid_file ]] || die 'Run disable before choosing another drive.'
  mountpoint -q "$mount_dir" && die "$mount_dir is already mounted."

  filesystem=$(validate_partition "$device")
  uuid=$(lsblk -dnro UUID -- "$device")
  [[ $uuid =~ ^[[:xdigit:]-]+$ ]] || die "Cannot determine a filesystem UUID for $device."
  uuid_device=/dev/disk/by-uuid/$uuid
  [[ $(readlink -f -- "$uuid_device") == "$device" ]] ||
    die "The UUID for $device does not resolve back to the selected device."

  require_idle_daemon
  if systemctl show "$daemon" -p Environment --value | grep -q 'NIX_CONFIG='; then
    die 'The daemon already sets NIX_CONFIG. Use its existing configuration to set build-dir.'
  fi
  [[ ! -L $mount_dir ]] || die "$mount_dir is a symlink."
  mkdir -p -- "$mount_dir"
  private_directory "$mount_dir" || die "$mount_dir must be owned by root and writable only by root."
  mount -t "$filesystem" -o rw,exec,nosuid,nodev -- "$uuid_device" "$mount_dir" ||
    die "Could not mount $device as $filesystem. Check the filesystem and kernel support."

  # Until activation succeeds, roll back any mount or override created here.
  trap 'if [[ -f $drop_in ]]; then
    rm -- "$drop_in"
    restart_daemon || true
  fi
  if umount -- "$mount_dir"; then rm -f -- "$uuid_file"; fi' EXIT

  printf '%s\n' "$uuid" > "$uuid_file"
  [[ $(findmnt -n -o UUID --mountpoint "$mount_dir") == "$uuid" ]] ||
    die 'The mounted filesystem does not match the selected drive.'
  private_directory "$mount_dir" ||
    die "The filesystem root must be owned by root and writable only by root."
  if [[ ! -e $build_dir && ! -L $build_dir ]]; then
    install -d -m 0755 -- "$build_dir"
  fi
  private_directory "$build_dir" ||
    die "$build_dir must be a real directory owned by root and writable only by root."
  probe_dir=$(mktemp -d "$build_dir/.nix-scratch-check.XXXXXX") ||
    die "Cannot create temporary files in $build_dir."
  rmdir -- "$probe_dir"

  mkdir -p -- "${drop_in%/*}"
  daemon_config > "$drop_in"
  restart_daemon || die 'The Nix daemon failed to start with USB scratch.'
  trap - EXIT
  show_status
}

disable_scratch() {
  local mounted_uuid
  if [[ -f $drop_in ]]; then
    cmp -s "$drop_in" <(daemon_config) || die "The override at $drop_in has other settings."
    require_idle_daemon
  fi
  if mountpoint -q "$mount_dir"; then
    mounted_uuid=$(findmnt -n -o UUID --mountpoint "$mount_dir")
    if [[ -f $uuid_file ]]; then
      [[ $(<"$uuid_file") == "$mounted_uuid" ]] ||
        die "The mounted filesystem at $mount_dir has changed."
    elif [[ -f $drop_in && -n $mounted_uuid ]]; then
      # Record mounts made by the earlier version so a busy unmount can be retried.
      printf '%s\n' "$mounted_uuid" > "$uuid_file"
    else
      die "$mount_dir is mounted outside this script."
    fi
  fi

  if [[ -f $drop_in ]]; then
    rm -- "$drop_in"
    if ! restart_daemon; then
      daemon_config > "$drop_in"
      restart_daemon || true
      die 'The normal daemon restart failed. The USB mount and override were retained.'
    fi
  fi
  if mountpoint -q "$mount_dir"; then
    umount -- "$mount_dir" ||
      die "$mount_dir is busy. Close programs using it, then run disable again."
  fi
  rm -f -- "$uuid_file"
  printf 'USB scratch is disabled.\n'
}

lock_scratch() {
  exec 9>/run/fortyflake-nix-scratch.lock
  flock -n 9 || die 'Another scratch setup is running.'
}

# This process is authorized before the build and accepts one cleanup decision.
wait_for_scratch_cleanup() {
  local original_mount decision
  ((EUID == 0)) || die 'The USB cleanup helper requires root.'
  usb_scratch_ready || die 'USB scratch is unavailable.'
  original_mount=$(findmnt -n -o ID,UUID --mountpoint "$mount_dir")
  printf 'ready\n'

  if ! read -r decision || [[ $decision != disable ]]; then
    return 0
  fi
  lock_scratch
  if ! mountpoint -q "$mount_dir" && ! scratch_configured; then
    printf 'USB scratch is already disabled.\n' >&2
    return 0
  fi
  [[ $(findmnt -n -o ID,UUID --mountpoint "$mount_dir") == "$original_mount" ]] ||
    die 'The scratch mount changed during the rebuild. Check its status before disabling it.'
  disable_scratch >&2
}

scratch_cleanup_choice() {
  local answer remaining deadline=$((SECONDS + 1800))
  printf '\nUSB scratch is still enabled. Disable it and unmount the drive, or leave it enabled?\n' >&2
  printf '  1) Disable and unmount (default after 30 minutes)\n  2) Leave enabled\n' >&2
  while (( (remaining = deadline - SECONDS) > 0 )); do
    if ! read -r -t "$remaining" -p 'Choose 1 or 2 [1]: ' answer; then
      printf '\nNo choice received. Disabling USB scratch.\n' >&2
      break
    fi
    case "$answer" in
      1|'') break ;;
      2) printf 'keep\n'; return ;;
      *) printf 'Enter 1 or 2.\n' >&2 ;;
    esac
  done
  printf 'disable\n'
}

rebuild() {
  local mode=$1 storage=$2 action=$3 executable directory=$PWD flake=. target entered
  local cleanup_pid cleanup_input cleanup_output ready decision result=0
  if [[ $mode == home ]]; then
    ((EUID != 0)) || die 'Launch this command as your normal user for a Home Manager switch.'
    executable=home-manager
    target="$(id -un)@$(uname -n)"
  else
    executable=nixos-rebuild
    target=$(uname -n)
  fi
  command -v "$executable" >/dev/null || die "$executable is not on PATH."

  while [[ $directory != / && ! -f $directory/flake.nix ]]; do
    directory=$(dirname -- "$directory")
  done
  if [[ -f $directory/flake.nix ]]; then
    flake=$directory
  fi
  read -r -p "Flake location [$flake]: " entered || return 0
  flake=${entered:-$flake}
  read -r -p "Flake configuration [$target]: " entered || return 0
  target=${entered:-$target}

  if [[ $storage == usb ]]; then
    if ! scratch_configured; then
      "$0" enable
    fi
    if ! scratch_configured; then
      printf 'Rebuild cancelled.\n'
      return 0
    fi
    usb_scratch_ready || die 'USB scratch is configured but unavailable. Check status before rebuilding.'
    printf 'Authorizing USB cleanup before the rebuild.\n'
    coproc USB_CLEANUP {
      if ((EUID == 0)); then
        exec "$0" wait-for-scratch-cleanup
      fi
      exec sudo -- "$(readlink -f -- "$0")" wait-for-scratch-cleanup
    }
    cleanup_pid=${USB_CLEANUP_PID:-}
    cleanup_input=${USB_CLEANUP[1]:-}
    cleanup_output=${USB_CLEANUP[0]:-}
    if [[ -z $cleanup_output ]] || ! read -r -u "$cleanup_output" ready || [[ $ready != ready ]]; then
      die 'Could not authorize USB cleanup. The rebuild was not started.'
    fi
    printf 'Temporary build files will go to the USB drive.\n'
  else
    if [[ -f $drop_in || -f $uuid_file ]]; then
      "$0" disable
    fi
    printf 'Temporary build files will go to the normal Nix scratch location.\n'
  fi

  printf 'Running %s %s for %s#%s.\n' "$executable" "$action" "$flake" "$target"
  if [[ $mode == system ]] && ((EUID != 0)); then
    sudo -- "$executable" "$action" --flake "$flake#$target" || result=$?
  else
    "$executable" "$action" --flake "$flake#$target" || result=$?
  fi
  if [[ $action == boot ]] && ((result == 0)); then
    printf 'The new NixOS configuration will take effect at the next reboot.\n'
  elif ((result != 0)); then
    printf 'The rebuild exited with status %s.\n' "$result" >&2
  fi
  if [[ $storage == usb ]]; then
    decision=$(scratch_cleanup_choice)
    if printf '%s\n' "$decision" >&"$cleanup_input" && wait "$cleanup_pid"; then
      if [[ $decision == keep ]]; then
        printf 'USB scratch is still enabled. Run %s disable before unplugging the drive.\n' "$command_name"
      fi
    else
      printf 'USB cleanup failed. Check %s status before unplugging the drive.\n' "$command_name" >&2
      if ((result == 0)); then
        result=1
      fi
    fi
  fi
  return "$result"
}

choose_step() {
  local answer
  printf '%s\n  1) %s\n  2) %s\n' "$1" "$2" "$3" >&2
  while read -r -p 'Choose 1 or 2 (q to cancel): ' answer; do
    case "$answer" in
      1|2) printf '%s\n' "$answer"; return ;;
      q|Q) return 1 ;;
      *) printf 'Enter 1, 2, or q.\n' >&2 ;;
    esac
  done
  return 1
}

wizard() {
  [[ -t 0 ]] || die 'Run without arguments in a terminal, or use list, status, enable DEVICE, or disable.'
  local choice mode=system storage=internal action=switch internal_label='Internal disk'
  printf '%s\n' 'Choose what to rebuild and where Nix should put temporary build files.'
  printf '%s\n' 'Downloads and finished packages always go to /nix/store.'
  show_status

  printf '\n'
  choice=$(choose_step 'What would you like to rebuild?' 'NixOS system' 'Home Manager') || return 0
  if [[ $choice == 2 ]]; then
    mode=home
  fi

  printf '\n'
  show_status
  if scratch_configured || [[ -f $uuid_file ]]; then
    internal_label='Internal disk (turn off USB scratch and unmount its drive)'
  fi
  choice=$(choose_step 'Where should temporary build files go?' "$internal_label" 'External USB drive') || return 0
  if [[ $choice == 2 ]]; then
    storage=usb
  fi

  if [[ $mode == system ]]; then
    printf '\n'
    choice=$(choose_step 'When should the new NixOS configuration take effect?' \
      'Switch (activate now and set as the boot default)' \
      'Boot (set as the boot default for the next reboot)') || return 0
    if [[ $choice == 2 ]]; then
      action=boot
    fi
  fi

  printf '\n'
  rebuild "$mode" "$storage" "$action"
}

case "${1:-wizard}" in
  wizard) wizard ;;
  list)
    (($# == 1)) || die 'Usage: list'
    mapfile -t devices < <(usb_partitions)
    (("${#devices[@]}" > 0)) || die 'No USB storage device was found.'
    printf 'Supported scratch filesystems: %s\n' "$supported_formats"
    lsblk -d -o PATH,SIZE,LABEL,FSTYPE,FSAVAIL,MOUNTPOINTS -- "${devices[@]}"
    ;;
  status)
    (($# == 1)) || die 'Usage: status'
    show_status
    ;;
  enable|disable)
    if [[ $1 == enable ]]; then
      (($# <= 2)) || die 'Usage: enable [DEVICE]'
      if scratch_configured; then
        die 'USB scratch is already configured. Run disable before choosing another drive.'
      fi
      if [[ $# == 2 ]]; then
        device=$2
      else
        device=$(select_partition)
        [[ -n $device ]] || exit 0
      fi
      resolved_device=$(readlink -f -- "$device") || die "Cannot resolve device $device."
      device=$resolved_device
      validate_partition "$device" >/dev/null
      set -- enable "$device"
    else
      (($# == 1)) || die 'Usage: disable'
    fi
    require_system_daemon
    if ((EUID != 0)); then
      command -v sudo >/dev/null || die "Run $command_name $1 as root."
      exec sudo -- "$(readlink -f -- "$0")" "$@"
    fi
    lock_scratch
    if [[ $1 == enable ]]; then
      enable_scratch "$2"
    else
      disable_scratch
    fi
    ;;
  wait-for-scratch-cleanup)
    (($# == 1)) || die 'Unexpected arguments for the USB cleanup helper.'
    wait_for_scratch_cleanup
    ;;
  help|-h|--help) usage ;;
  *) usage >&2; exit 1 ;;
esac
