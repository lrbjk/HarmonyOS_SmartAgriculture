import { http } from '@kit.NetworkKit';
import { router } from '@kit.ArkUI';
import { ApiResp, Telemetry, AlarmItem } from '../model/Telemetry';

// 真机调试改成电脑内网 IP，例如 http://192.168.1.20:8000
const BASE_URL: string = 'http://192.168.215.249:8000';

interface ControlBody {
  action: string;
  value: number;
}

async function request<T>(path: string,
                          method: http.RequestMethod = http.RequestMethod.GET,
                          body?: ControlBody): Promise<T> {
  const token = AppStorage.get<string>('token') ?? '';
  const resp = await http.createHttp().request(
    `${BASE_URL}${path}`,
    {
      method: method,
      header: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${token}`
      },
      extraData: body ? JSON.stringify(body) : undefined,
      connectTimeout: 5000,
      readTimeout: 5000
    });
  if (resp.responseCode === 401) {
    router.replaceUrl({ url: 'pages/Login' });
  }
  if (resp.responseCode !== 200) {
    throw new Error(`HTTP ${resp.responseCode}`);
  }
  const parsed = JSON.parse(resp.result as string) as ApiResp<T>;
  if (parsed.code !== 0) {
    throw new Error(parsed.message);
  }
  return parsed.data;
}

export function getLatest(devId: string): Promise<Telemetry> {
  return request<Telemetry>(`/api/v1/devices/${devId}/latest`);
}

export function getHistory(devId: string, hours: number = 24): Promise<Telemetry[]> {
  return request<Telemetry[]>(`/api/v1/devices/${devId}/history?hours=${hours}`);
}

export function control(devId: string, action: string, value: number): Promise<boolean> {
  return request<boolean>(`/api/v1/devices/${devId}/control`,
    http.RequestMethod.POST, { action, value });
}

export function getAlarms(devId: string): Promise<AlarmItem[]> {
  return request<AlarmItem[]>(`/api/v1/alarms?devId=${devId}`);
}

export function markRead(id: number): Promise<boolean> {
  return request<boolean>(`/api/v1/alarms/${id}/read`, http.RequestMethod.POST);
}
