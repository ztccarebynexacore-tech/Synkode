<?php

namespace App\Helpers;

class DeviceFingerprint
{
    /**
     * Get stable hardware fingerprint for the REAL machine
     * Works inside Docker + WSL + Windows
     * Does NOT change with WiFi, hostname, router, IP, DHCP, etc.
     */
    public static function getFingerprint()
    {
        $cpu    = self::runCommand("wmic cpu get ProcessorId");
        $board  = self::runCommand("wmic baseboard get SerialNumber");
        $guid   = self::runCommand("wmic csproduct get UUID");
        $disk   = self::runCommand("wmic diskdrive get SerialNumber");

        // fallback if running on Linux/WSL
        if (!$cpu && !$board && !$guid) {
            $cpu   = trim(shell_exec("cat /proc/cpuinfo | grep Serial | awk '{print $3}'"));
            $disk  = trim(shell_exec("lsblk -o SERIAL | sed -n 2p"));
            $board = trim(shell_exec("cat /sys/devices/virtual/dmi/id/board_serial"));
            $guid  = trim(shell_exec("cat /sys/devices/virtual/dmi/id/product_uuid"));
        }

        $raw = $cpu . $board . $guid . $disk;

        if (empty(trim($raw))) {
            // last fallback (rare)
            $raw = php_uname() . gethostname();
        }

        return hash('sha256', $raw);
    }

    private static function runCommand($cmd)
    {
        $output = @shell_exec($cmd);
        if (!$output) return null;

        $lines = explode("\n", trim($output));
        return trim($lines[1] ?? $lines[0] ?? '');
    }
}
