import { type AiKind, dailyLimits, type UseKind } from "../limits.ts";
import type { LimitScope } from "../errors.ts";

export type Caller = { device: string; ip: string };

export type QuotaDecision =
  | { outcome: "allowed"; left: number }
  | { outcome: "limit_reached"; scope: LimitScope }
  | { outcome: "ai_off" };

export type AnswerReport = {
  kind: AiKind;
  reason: "wrong" | "harmful" | "other";
  answer: string;
};

export type TokensUsed = { input: number; output: number };

/** Runs one of our SQL functions. Supabase in production, PGlite in tests. */
export type CallSql = (
  name: string,
  args: Record<string, unknown>,
) => Promise<unknown>;

export class Quota {
  constructor(private readonly sql: CallSql) {}

  async take(kind: UseKind, caller: Caller): Promise<QuotaDecision> {
    const limits = dailyLimits[kind];
    return await this.sql("consume_quota", {
      p_kind: kind,
      p_device: caller.device,
      p_ip: caller.ip,
      p_device_limit: limits.device,
      p_ip_limit: limits.ip,
      p_app_limit: limits.app,
    }) as QuotaDecision;
  }

  async finish(
    kind: AiKind,
    caller: Caller,
    ok: boolean,
    tokens: TokensUsed,
  ): Promise<void> {
    await this.sql("finish_ai_call", {
      p_kind: kind,
      p_device: caller.device,
      p_ok: ok,
      p_tokens_in: tokens.input,
      p_tokens_out: tokens.output,
    });
  }

  async saveReport({ kind, reason, answer }: AnswerReport): Promise<void> {
    await this.sql("save_report", {
      p_kind: kind,
      p_reason: reason,
      p_answer: answer,
    });
  }

  async status(
    kind: AiKind,
    caller: Caller,
  ): Promise<{ aiEnabled: boolean; left: number }> {
    const limits = dailyLimits[kind];
    const used = await this.sql("read_usage", {
      p_kind: kind,
      p_device: caller.device,
      p_ip: caller.ip,
    }) as { aiEnabled: boolean; device: number; ip: number; app: number };
    const left = Math.min(
      limits.device - used.device,
      limits.ip - used.ip,
      limits.app - used.app,
    );
    return { aiEnabled: used.aiEnabled, left: Math.max(0, left) };
  }
}

/** Calls SQL functions through Supabase's REST address with the secret key. */
export function supabaseSql(url: string, secretKey: string): CallSql {
  return async (name, args) => {
    const response = await fetch(`${url}/rest/v1/rpc/${name}`, {
      method: "POST",
      headers: { apikey: secretKey, "content-type": "application/json" },
      body: JSON.stringify(args),
      signal: AbortSignal.timeout(5_000),
    });
    const body = await response.text();
    if (!response.ok) throw new Error(`SQL ${name}: HTTP ${response.status}`);
    return body ? JSON.parse(body) : null;
  };
}
