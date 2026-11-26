// ============================================================================
// Supabase Edge Function: generate-tactic-ai (index.ts)
// 役割: メインAI (Google Gemini API) + サブAI (Cloudflare Workers AI) ハイブリッド戦術生成
// 配置先: supabase/functions/generate-tactic-ai/index.ts
// ============================================================================

import { serve } from "https://deno.land/std@0.177.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.39.0";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

const SYSTEM_PROMPT = `
あなたはFIBA/JBAルールに精通したプロのバスケットボール戦術アナリストです。
指定されたコート種別（half: 上側がゴールリング x=0.5, y=0.08 / full: 上下ゴール）の正規化座標系（x: 0.0〜1.0, y: 0.0〜1.0）に基づき、オフェンス5名(O1〜O5)・ディフェンス5名(D1〜D5)・ボール(BALL)の3〜5コマの戦術アニメーションJSONを出力してください。
必ず以下のJSON構造のみを出力し、Markdownのバッククォートや余計な説明文は一切含めないでください。

{
  "title": "戦術タイトル（30文字以内）",
  "description": "戦術の狙い・動きのポイント解説（日本語200文字以内）",
  "keyframes": {
    "version": 1,
    "fps": 30,
    "frames": [
      {
        "frameIndex": 0,
        "durationMs": 1500,
        "tokens": [
          { "id": "O1", "type": "offense", "label": "1", "x": 0.50, "y": 0.42 },
          { "id": "O2", "type": "offense", "label": "2", "x": 0.18, "y": 0.35 },
          { "id": "O3", "type": "offense", "label": "3", "x": 0.82, "y": 0.35 },
          { "id": "O4", "type": "offense", "label": "4", "x": 0.35, "y": 0.22 },
          { "id": "O5", "type": "offense", "label": "5", "x": 0.65, "y": 0.15 },
          { "id": "D1", "type": "defense", "label": "X1", "x": 0.42, "y": 0.32 },
          { "id": "D2", "type": "defense", "label": "X2", "x": 0.58, "y": 0.32 },
          { "id": "D3", "type": "defense", "label": "X3", "x": 0.22, "y": 0.16 },
          { "id": "D4", "type": "defense", "label": "X4", "x": 0.50, "y": 0.14 },
          { "id": "D5", "type": "defense", "label": "X5", "x": 0.78, "y": 0.16 },
          { "id": "BALL", "type": "ball", "label": "", "x": 0.51, "y": 0.41 }
        ],
        "strokes": [
          { "lineType": "cut_solid", "colorHex": "#EA580C", "points": [{"x":0.35,"y":0.22},{"x":0.50,"y":0.26}] }
        ]
      }
    ]
  }
}
`;

// 座標を 0.0〜1.0 の安全範囲にクランプするサニタイズ関数
function clamp(val: number): number {
  if (typeof val !== "number" || Number.isNaN(val)) return 0.5;
  return Math.min(1.0, Math.max(0.0, Number(val.toFixed(4))));
}

function sanitizeTacticJson(raw: any) {
  if (!raw?.keyframes?.frames || !Array.isArray(raw.keyframes.frames)) {
    throw new Error("INVALID_AI_JSON_STRUCTURE");
  }
  raw.keyframes.frames = raw.keyframes.frames.map((frame: any, idx: number) => ({
    frameIndex: idx,
    durationMs: frame.durationMs ?? 1500,
    tokens: (frame.tokens ?? []).map((t: any) => ({
      id: String(t.id ?? "O1"),
      type: ["offense", "defense", "ball"].includes(t.type) ? t.type : "offense",
      label: String(t.label ?? ""),
      x: clamp(t.x),
      y: clamp(t.y),
    })),
    strokes: (frame.strokes ?? []).map((s: any) => ({
      lineType: ["pass_dashed", "dribble_wave", "cut_solid"].includes(s.lineType) ? s.lineType : "cut_solid",
      colorHex: String(s.colorHex ?? "#EA580C"),
      points: (s.points ?? []).map((pt: any) => ({ x: clamp(pt.x), y: clamp(pt.y) })),
    })),
  }));
  return raw;
}

// メインAI: Google Gemini API 呼び出し
async function callGemini(userPrompt: string): Promise<any> {
  const apiKey = Deno.env.get("GEMINI_API_KEY");
  if (!apiKey) throw new Error("GEMINI_API_KEY_NOT_SET");

  const res = await fetch(
    `https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=${apiKey}`,
    {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        systemInstruction: { parts: [{ text: SYSTEM_PROMPT }] },
        contents: [{ role: "user", parts: [{ text: userPrompt }] }],
        generationConfig: {
          responseMimeType: "application/json",
          temperature: 0.4,
        },
      }),
    }
  );
  if (!res.ok) throw new Error(`GEMINI_HTTP_${res.status}`);
  const data = await res.json();
  const text = data.candidates?.[0]?.content?.parts?.[0]?.text;
  if (!text) throw new Error("GEMINI_EMPTY_RESPONSE");
  return sanitizeTacticJson(JSON.parse(text));
}

// サブAI: Cloudflare Workers AI 呼び出し（フォールバック）
async function callWorkersAI(userPrompt: string): Promise<any> {
  const accountId = Deno.env.get("CF_ACCOUNT_ID");
  const apiToken = Deno.env.get("CF_API_TOKEN");
  if (!accountId || !apiToken) throw new Error("WORKERS_AI_CREDENTIALS_NOT_SET");

  const res = await fetch(
    `https://api.cloudflare.com/client/v4/accounts/${accountId}/ai/run/@cf/meta/llama-4-scout-17b-16e-instruct`,
    {
      method: "POST",
      headers: {
        Authorization: `Bearer ${apiToken}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        messages: [
          { role: "system", content: SYSTEM_PROMPT },
          { role: "user", content: userPrompt },
        ],
        response_format: { type: "json_object" },
      }),
    }
  );
  if (!res.ok) throw new Error(`WORKERS_AI_HTTP_${res.status}`);
  const data = await res.json();
  const rawText = typeof data.result?.response === "string"
    ? data.result.response
    : JSON.stringify(data.result?.response);
  return sanitizeTacticJson(JSON.parse(rawText));
}

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) throw new Error("MISSING_AUTH_HEADER");

    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const supabaseAnonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
    const supabaseServiceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

    // 呼び出しユーザー検証
    const userClient = createClient(supabaseUrl, supabaseAnonKey, {
      global: { headers: { Authorization: authHeader } },
    });
    const { data: { user }, error: userErr } = await userClient.auth.getUser();
    if (userErr || !user) throw new Error("UNAUTHORIZED_USER");

    const { teamId, courtType, offenseType, situationNote } = await req.json();
    if (!teamId) throw new Error("TEAM_ID_REQUIRED");

    const adminClient = createClient(supabaseUrl, supabaseServiceKey);

    // 1. 権限検証（監督 または 作成権限ありプレイヤー）
    const { data: member } = await adminClient
      .from("team_members")
      .select("role, can_create_content")
      .eq("team_id", teamId)
      .eq("user_id", user.id)
      .single();

    if (!member || (member.role !== "coach" && !member.can_create_content)) {
      throw new Error("FORBIDDEN_NO_CREATE_PERMISSION");
    }

    // 2. 日次利用上限チェック（1チーム1日10回まで）
    const startOfDay = new Date();
    startOfDay.setUTCHours(0, 0, 0, 0);
    const { count } = await adminClient
      .from("ai_usage_logs")
      .select("*", { count: "exact", head: true })
      .eq("team_id", teamId)
      .gte("created_at", startOfDay.toISOString());

    const usedToday = count ?? 0;
    if (usedToday >= 10) {
      return new Response(
        JSON.stringify({ error: "DAILY_AI_QUOTA_EXCEEDED", message: "本日のAI戦術生成上限（10回）に達しました。" }),
        { status: 429, headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    // 3. AI実行（メイン: Gemini API → 失敗時サブ: Cloudflare Workers AI）
    const userPrompt = `コート種別: ${courtType === "full" ? "フルコート" : "ハーフコート"}\n戦術テーマ: ${offenseType}\n状況・補足: ${situationNote || "特になし"}`;
    let resultJson: any;
    let usedProvider: "gemini" | "workers_ai" = "gemini";

    try {
      resultJson = await callGemini(userPrompt);
    } catch (geminiErr) {
      console.warn("Gemini failed, falling back to Workers AI:", geminiErr);
      usedProvider = "workers_ai";
      resultJson = await callWorkersAI(userPrompt);
    }

    // 4. 利用履歴記録
    await adminClient.from("ai_usage_logs").insert({
      team_id: teamId,
      user_id: user.id,
      provider: usedProvider,
      prompt_summary: `${offenseType} / ${situationNote ?? ""}`.slice(0, 100),
    });

    return new Response(
      JSON.stringify({
        provider: usedProvider,
        remainingDailyQuota: 10 - (usedToday + 1),
        ...resultJson,
      }),
      { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } }
    );
  } catch (err: any) {
    return new Response(
      JSON.stringify({ error: err.message ?? "INTERNAL_ERROR" }),
      { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } }
    );
  }
});
