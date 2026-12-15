{self, ...}: {
  flake.modules.nixos.resourceLimits = {...}: {
    # --- Fork-bomb / process-exhaustion limits (defence in depth) ---
    # 1. PAM RLIMIT_NPROC: ceiling per real uid for login sessions (all but
    #    root, who stays able to recover the box). Threads count too.
    security.pam.loginLimits = [
      {
        domain = "*";
        type = "-";
        item = "nproc";
        value = "4096";
      }
    ];

    # 2. cgroup pids limits (TasksMax): kernel-enforced even if a process
    #    raises its own ulimit, and hierarchical — a child slice cannot
    #    exceed its parent. This is the hard backstop.
    #    Current idle use is ~750 tasks for joaov, so 8192 is ~10x headroom.
    systemd.slices = {
      "user".sliceConfig.TasksMax = "8192";
      "system".sliceConfig.TasksMax = "16384";
    };

    # 3. Manager default for any service without its own TasksMax.
    systemd.settings.Manager.DefaultTasksMax = "4096";

    # 4. Last-resort global ceiling (kernel threads-max here is 61178).
    boot.kernel.sysctl."kernel.pid_max" = 32768;

    # Companion for memory bombs: userspace OOM killer on cgroup pressure.
    systemd.oomd.enable = true;
  };
}
