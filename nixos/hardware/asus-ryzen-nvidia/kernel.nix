{ pkgs, lib, ... }: {

  # Kernel & Performance
  boot = {
    kernelModules = [
      "amdgpu"
      "nvidia"
      "nvidia_modeset"
      "nvidia_uvm"
      "nvidia_drm"
    ];
    kernelParams = [
      "nvidia-drm.modeset=1"
      "nvidia.NVreg_EnableGpuFirmware=1"
      #"nvidia.NVreg_PreserveVideoMemoryAllocations=1"
      "preempt=full"
      "threadirqs"
      "sysrq_always_enabled=1"
      # Ryzen CPU & Hybrid GPU Stability Parameters
      "amdgpu.dcdebugmask=0x10"
      "amdgpu.gpu_recovery=1"
      # Disable deep C-states for lower wakeup latency (real-time audio, low-latency tasks).
      # Remove this line on battery-sensitive or power-limited hardware.
      "processor.max_cstate=1"
      # CachyOS builds ZSWAP_DEFAULT_ON; in front of zram it compresses every page twice.
      "zswap.enabled=0"
      #"pcie_port_pm=off"
      # CachyOS builds MEM_ALLOC_PROFILING enabled by default; "never" drops the overhead and makes the sysctl read-only.
      "sysctl.vm.mem_profiling=never"
    ];
    kernelPackages = pkgs.cachyosKernels.linuxPackages-cachyos-latest;
    kernel.sysctl = {
      # Memory Management
      # 2147483642 ≈ INT_MAX. Effectively unlimited. Required for AI workloads
      # (stable diffusion, llm inference) and some games. Generic safe value: 2097152.
      "vm.max_map_count" = 2147483642;
      # 180 is a Linux extension (>100) that strongly biases toward zram over disk.
      # Only meaningful with zramSwap.enable = true. Without zram, use ≤ 60.
      "vm.swappiness" = 180;
      "vm.page-cluster" = 0;
      "vm.vfs_cache_pressure" = 50;
      # kswapd wakes earlier, so zram compresses ahead of direct reclaim.
      "vm.watermark_scale_factor" = 125;
      # Panic Recovery
      "kernel.panic" = 10;
      "kernel.panic_on_oops" = 1;
      "kernel.sysrq" = 502;
      # Scheduling
      "kernel.sched_cfs_bandwidth_slice_us" = 3000;
      # Network
      "net.core.netdev_max_backlog" = 16384;
      "net.core.somaxconn" = 8192;
      "net.ipv4.tcp_fastopen" = 3;
      "net.ipv4.tcp_slow_start_after_idle" = 0;
      "net.core.default_qdisc" = "fq";
      "net.ipv4.tcp_congestion_control" = "bbr";
      # Recover from PMTU black holes.
      "net.ipv4.tcp_mtu_probing" = 1;
    };
    # Unused protocol families an unprivileged socket() can autoload; install->true also blocks explicit loads.
    extraModprobeConfig = ''
      blacklist esp4
      install esp4 ${lib.getExe' pkgs.coreutils "true"}
      blacklist esp6
      install esp6 ${lib.getExe' pkgs.coreutils "true"}
      blacklist rxrpc
      install rxrpc ${lib.getExe' pkgs.coreutils "true"}
      blacklist rds
      install rds ${lib.getExe' pkgs.coreutils "true"}
      blacklist rds_tcp
      install rds_tcp ${lib.getExe' pkgs.coreutils "true"}
    '';
    # kdump kernel boots into a rescue shell to save /proc/vmcore; needs kexec,
    # so kernel.kexec_load_disabled must stay 0; the module also adds
    # nmi_watchdog=panic and softlockup_panic=1.
    crashDump = {
      enable = true;
      reservedMemory = "512M";
    };
  };

  # CachyOS adios scheduler for NVMe; stock default was none.
  services.udev.extraRules = ''
    ACTION=="add|change", KERNEL=="nvme[0-9]*n[0-9]*", ENV{DEVTYPE}=="disk", ATTR{queue/scheduler}="adios"
  '';

  hardware.uinput.enable = true;

  # sched_ext: scx_lavd (interactive/gaming-oriented; Auto mode adds power
  # management on battery). If it stalls or errors, the kernel ejects it and
  # falls back to EEVDF by itself; `scxctl stop` does the same by hand.
  services.scx-loader = {
    enable = true;
    config = {
      default_sched = "scx_lavd";
      default_mode = "Auto";
    };
  };
}
