pragma Singleton

import Quickshell

Singleton {
  function gigabytes(bytes) {
    const value = bytes / 1024 ** 3;
    return value >= 100 ? value.toFixed(0) : value.toFixed(1);
  }

  function usage(used, total) {
    return gigabytes(used) + "/" + gigabytes(total) + " GB";
  }

  function percent(ratio) {
    return Math.round(ratio * 100) + "%";
  }

  function rate(bytesPerSecond) {
    const units = ["B/s", "KB/s", "MB/s", "GB/s"];
    let value = bytesPerSecond;
    let unit = 0;

    while (value >= 1024 && unit < units.length - 1) {
      value /= 1024;
      unit++;
    }

    const digits = value < 10 && unit > 0 ? 1 : 0;
    return value.toFixed(digits) + " " + units[unit];
  }

  // Coarse remaining time as "2h 15m" (or "15m" under an hour)
  function remaining(seconds) {
    const total = Math.max(0, Math.floor(seconds));
    const h = Math.floor(total / 3600);
    const m = Math.floor((total % 3600) / 60);

    if (h > 0)
      return h + "h " + m + "m";
    return m + "m";
  }

  // Elapsed time as "h:mm:ss" (or "m:ss" under an hour)
  function duration(seconds) {
    const total = Math.max(0, Math.floor(seconds));
    const h = Math.floor(total / 3600);
    const m = Math.floor((total % 3600) / 60);
    const s = total % 60;
    const pad = value => String(value).padStart(2, "0");

    return h > 0 ? h + ":" + pad(m) + ":" + pad(s) : m + ":" + pad(s);
  }
}
