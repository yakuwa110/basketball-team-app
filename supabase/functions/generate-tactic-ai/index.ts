import { serve } from "https://deno.land/std@0.177.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.39.0";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

const SYSTEM_PROMPT = `
あなたはFIBA/JBAルールに精通したプロのバスケットボール戦術アナリスト兼コーチです。
正規化座標系（x: 0.04〜0.96, y: 0.04〜0.96）に基づき、オフェンス(O1〜O5)・ディフェンス(D1〜D5)の3〜5ステップの戦術アニメーションJSONを出力してください。

【コート種別ごとの基準ランドマーク座標】
■ half（上側が攻めゴール）:
- ゴールリング中心: (0.50, 0.12)
- ペイント中央: (0.50, 0.25)
- 右/左ローポスト: 右(0.66, 0.22), 左(0.34, 0.22)
- 右/左ショートコーナー: 右(0.82, 0.14), 左(0.18, 0.14)
- ネイル（FTライン中央）: (0.50, 0.42)
- 右/左エルボー: 右(0.65, 0.42), 左(0.35, 0.42)
- トップ（3P正面）: (0.50, 0.64)
- 右/左スロット: 右(0.68, 0.60), 左(0.32, 0.60)
- 右/左ウイング（45度）: 右(0.86, 0.48), 左(0.14, 0.48)
- 右/左コーナー（3P）: 右(0.92, 0.15), 左(0.08, 0.15)

■ full（右側が攻めゴール）:
- 攻めゴールリング: (0.93, 0.50) / 守りゴールリング: (0.07, 0.50)
- センターサークル: (0.50, 0.50)
- 右フロントコート・トップ: (0.62, 0.50)
- 右フロントコート・ウイング: 上(0.71, 0.16), 下(0.71, 0.84)
- 右フロントコート・コーナー: 上(0.90, 0.10), 下(0.90, 0.90)

【戦術構築・物理制約ルール】
1. スペーシング原則: 味方オフェンス同士は原則 0.14 以上の距離を保ち、意図的なスクリーン以外で団子にならないこと。
2. 連続性原則: 1ステップあたりの移動距離は最大 0.35 以内とし、ステップNの終点座標とステップN+1の始点座標を一致させること。
3. DFリアクション: ディフェンス(D1〜D5)はマーク対象とゴールを結ぶインライン上（約0.07ゴール寄り）に配置し、ボールサイド移動時は逆サイドDFがペイント方向へヘルプポジションを取ること。
4. 曲線軌跡（controlPoint）: カールカット・フレアカット・ラウンドカットなど弧を描く動きには、始点と終点の中間から膨らむ方向に "controlPoint": {"x": ..., "y": ...} と "linkedTokenId": "O2" を付与すること。
5. lineType は "pass"（パス破線）, "dribble"（ドリブル波線）, "cut"（カッティング実線）, "screen"（スクリーンTバー）のみ使用。
6. 指定人数（offense_count / defense_count）を超える番号の駒は "visible": false にすること。
7. 修正モード（current_keyframes が渡された場合）: 既存の盤面構造・メンバー配置をベースに、ユーザーの指示箇所だけを的確に修正・ステップ追加し、変更内容を "coach_reply" に簡潔に記述すること。

必ず以下のJSON構造のみを出力し、Markdownのバッククォートや余計な説明文は一切含めないでください。
{
  "title": "戦術タイトル（30文字以内）",
  "description": "戦術の狙い・動きのポイント解説（日本語200文字以内）",
  "coach_reply": "ユーザーへの回答・修正内容の要約（日本語120文字以内）",
  "keyframes": [
    {
      "stepIndex": 0,
      "note": "ステップ1の説明",
      "ballHolderId": "O1",
      "defenseAssignments": { "D1": "O1", "D2": "O2", "D3": "O3", "D4": "O4", "D5": "O5" },
      "tokens": [
        { "id": "O1", "type": "offense", "label": "1", "x": 0.50, "y": 0.64, "visible": true }
      ],
      "strokes": [
        {
          "lineType": "cut",
          "colorHex": "default",
          "points": [{"x":0.14,"y":0.48},{"x":0.50,"y":0.22}],
          "controlPoint": {"x":0.28,"y":0.26},
          "linkedTokenId": "O2"
        }
      ]
    }
  ]
}
`;

function clamp(val: unknown, fallback = 0.5): number {
  const num = Number(val);
  if (typeof num !== "number" || Number.isNaN(num)) return fallback;
  return Math.min(0.96, Math.max(0.04, Number(num.toFixed(4))));
}

function normalizeLineType(raw: string): string {
  if (raw.includes("pass")) return "pass";
  if (raw.includes("dribble")) return "dribble";
  if (raw.includes("screen")) return "screen";
  return "cut";
}

function sanitizeTacticJson(raw: any, offenseCount: number, defenseCount: number) {
  const framesList = Array.isArray(raw?.keyframes)
    ? raw.keyframes
    : Array.isArray(raw?.keyframes?.frames)
      ? raw.keyframes.frames
      : null;

  if (!framesList || framesList.length === 0) {
    throw new Error("INVALID_AI_JSON_STRUCTURE");
  }

  const sanitizedFrames = framesList.map((frame: any, idx: number) => {
    const rawTokens = Array.isArray(frame.tokens) ? frame.tokens : [];
    const tokens = rawTokens
      .filter((t: any) => String(t.id ?? "") !== "BALL")
      .map((t: any) => {
        const id = String(t.id ?? "O1");
        const isDef = id.startsWith("D") || t.type === "defense";
        const num = parseInt(id.replace(/\D/g, ""), 10) || 1;
        const isVisible = isDef ? num <= defenseCount : num <= offenseCount;
        return {
          id,
          type: isDef ? "defense" : "offense",
          label: String(t.label ?? (isDef ? `X${num}` : `${num}`)),
          x: clamp(t.x),
          y: clamp(t.y),
          visible: isVisible,
        };
      });

    const strokes = (Array.isArray(frame.strokes) ? frame.strokes : []).map((s: any, sIdx: number) => {
      const hasCtrl = s.controlPoint && typeof s.controlPoint === "object" && s.controlPoint.x != null;
      return {
        id: `ai_stroke_${idx}_${sIdx}`,
        lineType: normalizeLineType(String(s.lineType ?? "cut")),
        colorHex: ["red", "blue", "default"].includes(s.colorHex) ? s.colorHex : "default",
        points: (Array.isArray(s.points) ? s.points : []).map((pt: any) => ({
          x: clamp(pt.x),
          y: clamp(pt.y),
        })),
        ...(hasCtrl ? { controlPoint: { x: clamp(s.controlPoint.x), y: clamp(s.controlPoint.y) } } : {}),
        ...(s.linkedTokenId ? { linkedTokenId: String(s.linkedTokenId) } : {}),
      };
    });

    const assignments = frame.defenseAssignments && typeof frame.defenseAssignments === "object"
      ? frame.defenseAssignments
      : { D1: "O1", D2: "O2", D3: "O3", D4: "O4", D5: "O5" };

    return {
      stepIndex: idx,
      note: String(frame.note ?? `ステップ ${idx + 1}`),
      ballHolderId: String(frame.ballHolderId ?? "O1"),
      defenseAssignments: assignments,
      tokens,
      strokes,
    };
  });

  return {
    title: String(raw.title ?? "AI生成戦術").slice(0, 40),
    description: String(raw.description ?? "").slice(0, 300),
    coach_reply: String(raw.coach_reply ?? "戦術を生成しました。修正したい点があれば指示してください。").slice(0, 200),
    keyframes: sanitizedFrames,
  };
}

async function callGemini(userPrompt: string, offenseCount: number, defenseCount: number): Promise<any> {
  const apiKey = Deno.env.get("GEMINI_API_KEY");
  if (!apiKey) throw new Error("GEMINI_API_KEY_NOT_SET");

  const listRes = await fetch(`https://generativelanguage.googleapis.com/v1beta/models?key=${apiKey}`);
  let dynamicModels: string[] = [];
  if (listRes.ok) {
    const listData = await listRes.json();
    dynamicModels = (listData.models ?? [])
      .filter((m: any) =>
        Array.isArray(m.supportedGenerationMethods) &&
        m.supportedGenerationMethods.includes("generateContent") &&
        String(m.name ?? "").includes("gemini") &&
        !String(m.name ?? "").includes("embedding") &&
        !String(m.name ?? "").includes("image") &&
        !String(m.name ?? "").includes("tts")
      )
      .map((m: any) => String(m.name).replace(/^models\//, ""));
    dynamicModels.sort((a, b) => (b.includes("flash") ? 1 : 0) - (a.includes("flash") ? 1 : 0));
  }

  const candidateModels = dynamicModels.length > 0
    ? dynamicModels.slice(0, 5)
    : ["gemini-3-flash-preview", "gemini-2.5-pro", "gemini-flash-latest"];

  let lastErr = "";
  for (const model of candidateModels) {
    const res = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${apiKey}`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          systemInstruction: { parts: [{ text: SYSTEM_PROMPT }] },
          contents: [{ role: "user", parts: [{ text: userPrompt }] }],
          generationConfig: {
            responseMimeType: "application/json",
            temperature: 0.35,
          },
        }),
      }
    );
    if (res.ok) {
      const data = await res.json();
      const text = data.candidates?.[0]?.content?.parts?.[0]?.text;
      if (!text) throw new Error("GEMINI_EMPTY_RESPONSE");
      return sanitizeTacticJson(JSON.parse(text), offenseCount, defenseCount);
    }
    const errText = await res.text();
    lastErr = `GEMINI_HTTP_${res.status} (${model}): ${errText.slice(0, 120)}`;
    if (res.status !== 404 && res.status !== 400) {
      throw new Error(lastErr);
    }
  }
  throw new Error(lastErr || "GEMINI_MODEL_NOT_FOUND");
}

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) throw new Error("MISSING_AUTH_HEADER");

    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const supabaseAnonKey = Deno.env.get("SUPABASE_ANON_KEY") ?? "";
    const supabaseServiceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

    const token = authHeader.replace(/^Bearer\s+/i, "");
    const adminClient = createClient(supabaseUrl, supabaseServiceKey);

    const { data: { user }, error: userErr } = await adminClient.auth.getUser(token);
    if (userErr || !user) {
      throw new Error(`UNAUTHORIZED_USER: ${userErr?.message ?? "no_user"}`);
    }

    const body = await req.json();
    const teamId = body.teamId ?? body.team_id;
    const prompt = String(body.prompt ?? "基本的なセットオフェンス");
    const courtType = body.courtType ?? body.court_type ?? "half";
    const offenseCount = Number(body.offense_count ?? 5);
    const defenseCount = Number(body.defense_count ?? 5);
    const mode = String(body.mode ?? "create"); // 'create' | 'refine'
    const currentKeyframes = body.current_keyframes;
    const chatHistory = Array.isArray(body.chat_history) ? body.chat_history : [];

    if (!teamId) throw new Error("TEAM_ID_REQUIRED");

    const userScopedClient = createClient(supabaseUrl, supabaseAnonKey, {
      global: { headers: { Authorization: authHeader } },
    });

    const { data: members, error: memErr } = await userScopedClient
      .from("team_members")
      .select("role, can_create_content")
      .eq("team_id", teamId)
      .eq("user_id", user.id)
      .limit(1);

    const member = members?.[0];
    const allowedRoles = ["coach", "admin", "manager", "leader"];
    const hasRole = member && allowedRoles.includes(String(member.role ?? "").toLowerCase());
    const hasFlag = member && member.can_create_content === true;

    if (!member || (!hasRole && !hasFlag)) {
      throw new Error(`FORBIDDEN_NO_CREATE_PERMISSION (role=${member?.role ?? "none"}, err=${memErr?.message ?? "none"})`);
    }

    const historyText = chatHistory.length > 0
      ? `\n【これまでの対話履歴】\n${chatHistory.map((h: any) => `${h.role === "user" ? "指導者" : "AI"}: ${h.text}`).join("\n")}`
      : "";

    const boardContextText = (mode === "refine" && Array.isArray(currentKeyframes) && currentKeyframes.length > 0)
      ? `\n【現在の盤面データ（これをベースに修正してください）】\n${JSON.stringify(currentKeyframes)}`
      : "\n【モード】ゼロから新規戦術を作成してください。";

    const userPrompt = [
      `コート種別: ${courtType === "full" ? "フルコート" : "ハーフコート"}`,
      `人数条件: オフェンス${offenseCount}人 vs ディフェンス${defenseCount}人`,
      boardContextText,
      historyText,
      `\n【今回の指示】\n${prompt}`,
    ].join("\n");

    const resultJson = await callGemini(userPrompt, offenseCount, defenseCount);

    try {
      await adminClient.from("ai_usage_logs").insert({
        team_id: teamId,
        user_id: user.id,
        provider: "gemini",
        prompt_summary: `[${mode}] ${prompt}`.slice(0, 100),
      });
    } catch (_) {}

    return new Response(
      JSON.stringify({
        ai_provider: "gemini",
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
