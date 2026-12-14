import { Telemetry } from '../model/Telemetry';

export interface Bucket {
  start: number;
  count: number;
  mean: number;
}

// The mock samples from now-24h to now-5min. Keep gaps instead of inventing values.
export function hourly(data: Telemetry[], now: number): Bucket[] {
  const start = now - 86400;
  const bins: Bucket[] = [];
  for (let i = 0; i < 24; i++) {
    bins.push({ start: start + i * 3600, count: 0, mean: 0 });
  }
  for (const row of data) {
    if (!Number.isFinite(row.ts) || !Number.isFinite(row.temp) || row.ts < start || row.ts > now) continue;
    const bin = bins[Math.min(23, Math.floor((row.ts - start) / 3600))];
    bin.count++;
    bin.mean += (row.temp - bin.mean) / bin.count;
  }
  return bins.some((bin: Bucket) => bin.count > 0) ? bins : [];
}
