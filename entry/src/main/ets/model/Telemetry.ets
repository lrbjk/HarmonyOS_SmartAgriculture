export interface Telemetry {
  ts: number;
  seq: number;
  devId: string;
  temp: number;
  humi: number;
  lux: number;
  fan: number;
  light: number;
}

export interface AlarmItem {
  id: number;
  ts: number;
  devId: string;
  type: string;
  level: string;
  value: number;
  threshold: number;
  status: string;
  read: boolean;
}

export interface ApiResp<T> {
  code: number;
  message: string;
  data: T;
}
