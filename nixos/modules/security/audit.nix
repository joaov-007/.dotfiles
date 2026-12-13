{
  self,
  inputs,
  lib,
  pkgs,
  ...
}: {
  flake.modules.nixos.audit = { pkgs, ... }: {
    # Critical CIS-style audit rules for bacon.
    # security.audit.rules (list of rule strings) is written by NixOS to
    # /etc/audit/rules.d/ and auditd loads them at boot, so they reach
    # the kernel. Only paths that exist on this host are included.
    security.audit.rules =
      [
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
        "-w /var/log/audit -p wa -k audit_log_dir"
        "-w /run/current-system/sw/bin/su -p x -k su_binary"
        "-w /run/current-system/sw/bin/passwd -p x -k passwd_binary"
        "-w /run/current-system/sw/bin/doas -p x -k doas_binary"
        "-w /run/current-system/sw/bin/mount -p x -k mount_binary"
        "-w /run/current-system/sw/bin/umount -p x -k umount_binary"
      ];

    # Drop-in dir for runtime rule additions (kept in sync with NixOS)
    security.audit.package = pkgs.auditd;

    # Kernel-level tuning knobs (values chosen for low-noise, high-signal)
    security.auditd.settings = {
      # keep enough room for critical rules
      space_left = 75000;
      admin_space_left = 50000;
      # audit rule count limits
      max_rules = 30000;
    };
  };
}
