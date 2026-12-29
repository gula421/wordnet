import os
import json
import time
from datetime import datetime, timezone
from dotenv import load_dotenv
from supabase import create_client, Client
from google import genai
from google.genai import types
from google.genai import errors as genai_errors

load_dotenv()

SUPABASE_URL = os.environ["SUPABASE_URL"]
SUPABASE_KEY = os.environ["SUPABASE_SERVICE_ROLE_KEY"]
GEMINI_API_KEY = os.environ["GEMINI_API_KEY"]

supabase: Client = create_client(SUPABASE_URL, SUPABASE_KEY)
ai_client = genai.Client(api_key=GEMINI_API_KEY)

ALLOWED_TAGS = {"daily", "business", "formal", "written", "figurative", "literal"}

CANDIDATE_MODELS = [
    "gemini-3.5-flash-lite",
    "gemini-3.1-flash-lite",
    "gemini-3.5-flash",
]

# 保守的節流設定，避免觸發 RPM 限制
MAX_ROUNDS = 2                # 最多跑幾輪 candidate_models
DELAY_BETWEEN_MODELS = 15     # 切換模型前等待秒數
DELAY_BETWEEN_ROUNDS = 65     # 整輪都失敗時等待超過 1 分鐘再重試
DELAY_ON_429 = 65             # 若真的遇到 429，強制冷卻超過 1 分鐘

PROMPT_TEMPLATE = """
你是一位德語語言學專家與現代德語母語者。請針對指定的德語構詞目標，生成適合建立「構詞網絡（Morphological Network）」資料庫的 JSON。

本次目標：
- 類型：{seed_type}
- 值：{seed_value}

### 生成規則
1. 只收錄 B1–C1 在現代生活、新聞或職場中實際常用的高頻字，列出最常見的 8～10 個衍生詞。
2. `prefixes` 與 `suffixes` 皆使用字串陣列，例如 `["auf"]`、`["ver", "ab"]` 或 `[]`。
3. `root` 填寫基礎原形字根（例如 `stehen`、`geben`、`mög`），保持一致。
4. 若為動詞，`separable` 填 `true` 或 `false`，非動詞填 `null`。
5. 每個字的 `senses` 最多 1～3 個最常見意思：
   - `id` 格式為 `{{word_id}}_{{序號}}`，例如 `aufstehen_1`。
   - `meaning_zh`：簡潔準確的繁體中文。
   - `tag`：只能從 `daily`、`business`、`formal`、`written`、`figurative`、`literal` 中擇一。
   - `is_literal`：布林值（字面物理/空間意義為 `true`，抽象延伸為 `false`）。
   - `sentence_de`：自然現代德語例句（8～12 個字以內），可分離動詞須正確分離。
   - `sentence_zh`：對應繁體中文翻譯。
6. 若本次目標是 `prefix` 或 `suffix`，請在 `affix_info` 填寫核心意象；若是 `root`，`affix_info` 填 `null`。

### 輸出 JSON 結構（只輸出合法 JSON Object）
{{
  "affix_info": {{
    "affix": "{seed_value}",
    "type": "{seed_type}",
    "separable": true,
    "core_meaning_zh": "向上、打開、放到上面、結束／徹底",
    "description_zh": "空間上常帶有由下往上或開啟的畫面感，抽象延伸常表示完成或開始。"
  }},
  "words": [
    {{
      "word_id": "aufstehen",
      "word": "aufstehen",
      "pos": "verb",
      "separable": true,
      "prefixes": ["auf"],
      "root": "stehen",
      "suffixes": [],
      "senses": [
        {{
          "id": "aufstehen_1",
          "meaning_zh": "站起來",
          "tag": "literal",
          "is_literal": true,
          "sentence_de": "Alle stehen auf, als sie den Raum betritt.",
          "sentence_zh": "當她走進房間時，大家都站了起來。"
        }}
      ]
    }}
  ]
}}
"""


def fetch_next_seed():
    res = (
        supabase.table("de_morph_seeds")
        .select("*")
        .eq("status", "pending")
        .order("priority", desc=False)
        .order("id", desc=False)
        .limit(1)
        .execute()
    )
    return res.data[0] if res.data else None


def is_503_error(exc: Exception) -> bool:
    code = getattr(exc, "code", None)
    msg = str(exc).upper()
    return code == 503 or "503" in msg or "UNAVAILABLE" in msg or "OVERLOADED" in msg


def is_429_error(exc: Exception) -> bool:
    code = getattr(exc, "code", None)
    msg = str(exc).upper()
    return code == 429 or "429" in msg or "RESOURCE_EXHAUSTED" in msg or "RATE" in msg


def call_llm(seed_type: str, seed_value: str) -> dict:
    prompt = PROMPT_TEMPLATE.format(seed_type=seed_type, seed_value=seed_value)
    last_err = None

    for round_idx in range(1, MAX_ROUNDS + 1):
        print(f"--- LLM attempt round {round_idx}/{MAX_ROUNDS} ---")
        for model_idx, model_name in enumerate(CANDIDATE_MODELS):
            try:
                print(f"Calling model: {model_name}")
                response = ai_client.models.generate_content(
                    model=model_name,
                    contents=prompt,
                    config=types.GenerateContentConfig(
                        response_mime_type="application/json",
                        temperature=0.3,
                    ),
                )
                return json.loads(response.text)

            except (genai_errors.APIError, Exception) as e:
                last_err = e
                if is_503_error(e):
                    print(f"[{model_name}] 503 error / unavailable: {e}")
                    if model_idx < len(CANDIDATE_MODELS) - 1:
                        print(f"Waiting {DELAY_BETWEEN_MODELS}s before switching to next model...")
                        time.sleep(DELAY_BETWEEN_MODELS)
                    continue
                elif is_429_error(e):
                    print(f"[{model_name}] 429 rate limit hit: {e}")
                    print(f"Cooling down for {DELAY_ON_429}s to respect RPM limit...")
                    time.sleep(DELAY_ON_429)
                    continue
                else:
                    # 其他非暫時性錯誤（例如 JSON 格式錯誤或參數錯誤），直接拋出避免浪費額度
                    raise

        if round_idx < MAX_ROUNDS:
            print(f"All models failed in round {round_idx}. Waiting {DELAY_BETWEEN_ROUNDS}s before retrying...")
            time.sleep(DELAY_BETWEEN_ROUNDS)

    raise RuntimeError(f"All candidate models failed after {MAX_ROUNDS} rounds. Last error: {last_err}")


def save_to_supabase(data: dict, seed: dict):
    # 1. 若為 prefix / suffix，寫入核心意象（已存在則略過）
    affix_info = data.get("affix_info")
    if affix_info and seed["type"] in ("prefix", "suffix"):
        prefix_code = "pre" if seed["type"] == "prefix" else "suf"
        affix_row = {
            "id": f"{prefix_code}_{seed['value']}",
            "affix": seed["value"],
            "type": seed["type"],
            "separable": affix_info.get("separable") if seed["type"] == "prefix" else None,
            "core_meaning_zh": affix_info.get("core_meaning_zh", ""),
            "description_zh": affix_info.get("description_zh", ""),
        }
        supabase.table("de_morph_affixes").upsert(affix_row, on_conflict="id", ignore_duplicates=True).execute()

    # 2. 寫入 words 與 senses（皆使用 ignore_duplicates=True，避免覆蓋手動編輯與學習進度）
    words_list = data.get("words", [])
    for w in words_list:
        word_row = {
            "word_id": w["word_id"].strip().lower(),
            "word": w["word"].strip(),
            "pos": w.get("pos", "verb"),
            "separable": w.get("separable"),
            "prefixes": w.get("prefixes", []),
            "root": w.get("root", "").strip().lower(),
            "suffixes": w.get("suffixes", []),
        }
        supabase.table("de_morph_words").upsert(word_row, on_conflict="word_id", ignore_duplicates=True).execute()

        for idx, s in enumerate(w.get("senses", []), start=1):
            tag = s.get("tag", "daily")
            if tag not in ALLOWED_TAGS:
                tag = "daily"
            sense_row = {
                "id": f"{word_row['word_id']}_{idx}",
                "word_id": word_row["word_id"],
                "meaning_zh": s["meaning_zh"].strip(),
                "tag": tag,
                "is_literal": bool(s.get("is_literal", False)),
                "sentence_de": s["sentence_de"].strip(),
                "sentence_zh": s["sentence_zh"].strip(),
                "sort_order": idx,
            }
            supabase.table("de_morph_senses").upsert(sense_row, on_conflict="id", ignore_duplicates=True).execute()


def main():
    seed = fetch_next_seed()
    if not seed:
        print("No pending seeds left.")
        return

    print(f"Processing seed [{seed['id']}]: {seed['type']} = {seed['value']}")
    supabase.table("de_morph_seeds").update({"status": "processing"}).eq("id", seed["id"]).execute()

    try:
        result = call_llm(seed["type"], seed["value"])
        save_to_supabase(result, seed)
        supabase.table("de_morph_seeds").update({
            "status": "done",
            "processed_at": datetime.now(timezone.utc).isoformat(),
            "last_error": None,
        }).eq("id", seed["id"]).execute()
        print(f"Done! Inserted/checked {len(result.get('words', []))} words.")
    except Exception as e:
        # 如果是 503/429 等暫時性錯誤，改回 pending 讓下次排程自動重試
        is_transient = is_503_error(e) or is_429_error(e) or "All candidate models failed" in str(e)
        next_status = "pending" if is_transient else "error"
        supabase.table("de_morph_seeds").update({
            "status": next_status,
            "last_error": str(e)[:500],
        }).eq("id", seed["id"]).execute()
        print(f"Error processing seed (set status to {next_status}): {e}")
        raise


if __name__ == "__main__":
    main()