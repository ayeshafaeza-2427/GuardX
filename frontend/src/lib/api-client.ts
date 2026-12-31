export const API_CONFIG = {
  baseUrl: process.env.NEXT_PUBLIC_API_BASE_URL || "http://127.0.0.1:8000/api/v1",
  wsBaseUrl: process.env.NEXT_PUBLIC_WS_BASE_URL || "ws://127.0.0.1:8000/api/v1/ws",
  useMockApi: process.env.NEXT_PUBLIC_USE_MOCK_API === "true",
  showDemoBanner: process.env.NEXT_PUBLIC_DEMO_MODE_BANNER === "true",
};

export const APP_META = {
  name: "GuardX",
  tagline: "Intelligence that protects.",
  previousName: "ResQ AI",
  version: "v5.0",
};

export class ApiClientError extends Error {
  status: number;
  detail?: unknown;

  constructor(message: string, status: number, detail?: unknown) {
    super(message);
    this.name = "ApiClientError";
    this.status = status;
    this.detail = detail;
  }
}

const ACCESS_TOKEN_KEY = "guardx_access_token";
const REFRESH_TOKEN_KEY = "guardx_refresh_token";

export function getAccessToken(): string | null {
  if (typeof window === "undefined") return null;
  try {
    return window.localStorage.getItem(ACCESS_TOKEN_KEY);
  } catch {
    return null;
  }
}

export function getRefreshToken(): string | null {
  if (typeof window === "undefined") return null;
  try {
    return window.localStorage.getItem(REFRESH_TOKEN_KEY);
  } catch {
    return null;
  }
}

export function setAuthTokens(accessToken: string, refreshToken?: string): void {
  if (typeof window === "undefined") return;
  try {
    window.localStorage.setItem(ACCESS_TOKEN_KEY, accessToken);
    if (refreshToken) {
      window.localStorage.setItem(REFRESH_TOKEN_KEY, refreshToken);
    }
  } catch {
    // Ignore storage quota errors
  }
}

export function setAccessToken(token: string | null): void {
  if (token) {
    setAuthTokens(token);
  } else {
    clearAuthTokens();
  }
}

export function clearAuthTokens(): void {
  if (typeof window === "undefined") return;
  try {
    window.localStorage.removeItem(ACCESS_TOKEN_KEY);
    window.localStorage.removeItem(REFRESH_TOKEN_KEY);
  } catch {
    // Ignore
  }
}

function extractErrorMessage(errBody: unknown, fallback: string): string {
  if (errBody && typeof errBody === "object") {
    const rec = errBody as Record<string, unknown>;
    if (rec.error && typeof rec.error === "object") {
      const inner = rec.error as Record<string, unknown>;
      if (typeof inner.message === "string" && inner.message.trim()) return inner.message;
    }
    if (typeof rec.detail === "string" && rec.detail.trim()) return rec.detail;
  }
  return fallback;
}

let refreshPromise: Promise<string | null> | null = null;

async function attemptTokenRefresh(): Promise<string | null> {
  const refresh = getRefreshToken();
  if (!refresh) return null;
  if (!refreshPromise) {
    refreshPromise = (async () => {
      try {
        const res = await fetch(`${API_CONFIG.baseUrl}/auth/refresh`, {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ refresh_token: refresh }),
        });
        if (!res.ok) {
          clearAuthTokens();
          return null;
        }
        const json = (await res.json()) as { access_token: string; refresh_token: string };
        setAuthTokens(json.access_token, json.refresh_token);
        return json.access_token;
      } catch {
        return null;
      } finally {
        refreshPromise = null;
      }
    })();
  }
  return refreshPromise;
}

export interface RequestOptions extends RequestInit {
  timeoutMs?: number;
  skipAuth?: boolean;
  _retried?: boolean;
}

export async function apiRequest<T>(path: string, options: RequestOptions = {}): Promise<T> {
  const { timeoutMs = 10000, skipAuth = false, _retried = false, headers, ...rest } = options;
  const controller = new AbortController();
  const timeoutId = setTimeout(() => controller.abort(), timeoutMs);

  const token = skipAuth ? null : getAccessToken();
  const mergedHeaders: HeadersInit = {
    "Content-Type": "application/json",
    ...(token ? { Authorization: `Bearer ${token}` } : {}),
    ...headers,
  };

  try {
    const response = await fetch(`${API_CONFIG.baseUrl}${path}`, {
      ...rest,
      headers: mergedHeaders,
      signal: controller.signal,
    });

    if (response.status === 401 && !skipAuth && !_retried && getRefreshToken()) {
      const nextToken = await attemptTokenRefresh();
      if (nextToken) {
        return apiRequest<T>(path, { ...options, _retried: true });
      }
    }

    if (!response.ok) {
      let errBody: unknown = undefined;
      try {
        errBody = await response.json();
      } catch {
        errBody = await response.text().catch(() => undefined);
      }
      const msg = extractErrorMessage(errBody, `Request failed (${response.status}): ${response.statusText}`);
      throw new ApiClientError(msg, response.status, errBody);
    }

    if (response.status === 204) {
      return undefined as T;
    }

    return (await response.json()) as T;
  } catch (err) {
    if (err instanceof ApiClientError) throw err;
    if (err instanceof DOMException && err.name === "AbortError") {
      throw new ApiClientError("Request timed out. Verify the GuardX backend is running.", 408);
    }
    throw new ApiClientError(
      err instanceof Error ? err.message : "Network error while contacting GuardX API",
      0
    );
  } finally {
    clearTimeout(timeoutId);
  }
}
