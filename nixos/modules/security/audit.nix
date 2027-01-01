{
  self,
  inputs,
  lib,
  pkgs,
  ...
}:
{
  flake.modules.nixos.audit = { pkgs, ... }: {
    # Critical CIS-style audit rules for bacon.
    # security.audit.rules (list of rule strings) is written by NixOS to
    # /etc/audit/rules.d/ and auditd loads them at boot, so they reach
    # the kernel. Only paths that exist on this host are included.
    security.audit.rules = [
      # --- Critical file/dir watches (identity, boot, state files) ---
      "-w /etc/passwd -p wa -k identity_passwd"
      "-w /etc/group -p wa -k identity_group"
      "-w /etc/shadow -p wa -k identity_shadow"
      "-w /etc/hosts -p wa -k etc_hosts"
      "-w /etc/resolv.conf -p wa -k etc_resolv_conf"
      "-w /etc/nsswitch.conf -p wa -k etc_nsswitch"
      "-w /etc/systemd -p wa -k etc_systemd"
      "-w /etc/login.defs -p wa -k etc_login_defs"
      "-w /etc/pam.d -p wa -k etc_pam_d"
      "-w /etc/ld.so.conf -p wa -k etc_ld_so_conf"
      "-w /etc/nix -p wa -k etc_nix"
      "-w /var/log/audit -p wa -k audit_log_dir"
      "-w /run/utmp -p wa -k session_utmp"
      "-w /var/log/lastlog -p wa -k log_lastlog"
      "-w /var/log/wtmp -p wa -k log_wtmp"
      "-w /var/log/btmp -p wa -k log_btmp"
      "-w /run/current-system/sw/bin/su -p x -k su_binary"
      "-w /run/current-system/sw/bin/passwd -p x -k passwd_binary"
      "-w /run/current-system/sw/bin/doas -p x -k doas_binary"
      "-w /run/current-system/sw/bin/mount -p x -k mount_binary"
      "-w /run/current-system/sw/bin/umount -p x -k umount_binary"

      # --- High-signal syscalls (kernel modules, time tampering) ---
      "-a always,exit -F arch=b64 -S init_module,finit_module,delete_module -k kernel_modules"
      "-a always,exit -F arch=b64 -S adjtimex,settimeofday,clock_settime -k time_change"
      "-w /etc/localtime -p wa -k time_change"

      # --- Audit config itself (tamper evidence) ---
      "-w /etc/audit -p wa -k auditconfig"

      # --- Privilege escalation and process injection ---
      "-a always,exit -F arch=b64 -S execve -C uid!=euid -F euid=0 -k execpriv"
      "-a always,exit -F arch=b32 -S execve -C uid!=euid -F euid=0 -k execpriv"
      "-a always,exit -F arch=b64 -S ptrace -k ptrace"

      # --- Mounts, deletions and failed access by real users ---
      "-a always,exit -F arch=b64 -S mount -F auid>=1000 -F auid!=unset -k mounts"
      "-a always,exit -F arch=b32 -S mount -F auid>=1000 -F auid!=unset -k mounts"
      "-a always,exit -F arch=b64 -S unlink,unlinkat,rename,renameat,renameat2 -F auid>=1000 -F auid!=unset -k delete"
      "-a always,exit -F arch=b32 -S unlink,unlinkat,rename,renameat -F auid>=1000 -F auid!=unset -k delete"
      "-a always,exit -F arch=b64 -S open,openat,truncate,ftruncate -F exit=-EACCES -F auid>=1000 -F auid!=unset -k access"
      "-a always,exit -F arch=b64 -S open,openat,truncate,ftruncate -F exit=-EPERM -F auid>=1000 -F auid!=unset -k access"
      "-a always,exit -F arch=b32 -S open,openat,truncate,ftruncate -F exit=-EACCES -F auid>=1000 -F auid!=unset -k access"
      "-a always,exit -F arch=b32 -S open,openat,truncate,ftruncate -F exit=-EPERM -F auid>=1000 -F auid!=unset -k access"

      # --- User-owned secrets and the configuration that defines this host ---
      "-w /home/joaov/.ssh -p wa -k ssh_keys"
      "-w /home/joaov/.dotfiles -p wa -k nixos_config"
    ];

    # Kernel queue sized for the busier rule set above (NixOS default is 1024).
    security.audit.backlogLimit = 8192;

    # Drop-in dir for runtime rule additions (kept in sync with NixOS)
    security.audit.package = pkgs.audit;

    # Kernel-level tuning knobs (values chosen for low-noise, high-signal)
    security.auditd.settings = {
      # auditd.conf space values are in MiB in audit >= 4 (75000 would mean
      # 73 GiB and trip the default SUSPEND action on this small tmpfs).
      space_left = 75;
      admin_space_left = 50;
      # NOTE: do not add max_rules here -- it is not a valid auditd.conf
      # keyword in audit 4.2.1; auditd exits NOTCONFIGURED (status 6) on
      # unknown keywords, leaving the kernel queue undrained
      # ("kauditd hold queue overflow" spam).
    };
  };
}
