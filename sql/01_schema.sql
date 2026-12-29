-- =====================================================================
-- 德語構詞網絡 (WortNetz) 完整 Database Schema (Supabase / PostgreSQL)
-- Table Prefix: de_morph_
-- =====================================================================

-- 0. 共用的 updated_at 自動更新函數
CREATE OR REPLACE FUNCTION de_morph_set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- 1. 前綴 / 後綴字典表 (記錄核心意象，GUI 切換時顯示總結提示)
CREATE TABLE IF NOT EXISTS de_morph_affixes (
    id              TEXT PRIMARY KEY,              -- 例如: 'pre_auf', 'pre_ab', 'suf_weise'
    affix           TEXT NOT NULL,                 -- 例如: 'auf', 'ab', 'weise'
    type            TEXT NOT NULL CHECK (type IN ('prefix', 'suffix')),
    separable       BOOLEAN,                       -- 可分離前綴 true/false，後綴為 NULL
    core_meaning_zh TEXT NOT NULL,                 -- 核心空間/語意意象總結
    description_zh  TEXT,                          -- 進階說明或常見變化
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 2. 詞彙主表
CREATE TABLE IF NOT EXISTS de_morph_words (
    word_id         TEXT PRIMARY KEY,              -- 例如: 'aufstehen'
    word            TEXT NOT NULL,                 -- 例如: 'aufstehen'
    pos             TEXT NOT NULL,                 -- 'verb', 'noun', 'adj', 'adv'
    separable       BOOLEAN,                       -- 動詞是否可分離
    prefixes        TEXT[] NOT NULL DEFAULT '{}',  -- 例如: ARRAY['auf'] 或 ARRAY['ver', 'ab']
    root            TEXT NOT NULL,                 -- 例如: 'stehen', 'mög', 'normal'
    suffixes        TEXT[] NOT NULL DEFAULT '{}',  -- 例如: ARRAY['lich'] 或 ARRAY['weise']
    notes           TEXT,                          -- 補充說明（例如動詞三態、不規則變化）
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_de_morph_words_prefixes ON de_morph_words USING GIN (prefixes);
CREATE INDEX IF NOT EXISTS idx_de_morph_words_suffixes ON de_morph_words USING GIN (suffixes);
CREATE INDEX IF NOT EXISTS idx_de_morph_words_root     ON de_morph_words (root);

-- 3. 釋義與例句表 (一對多掛在 words 下面，含學習狀態與編輯時間)
CREATE TABLE IF NOT EXISTS de_morph_senses (
    id              TEXT PRIMARY KEY,              -- 例如: 'aufstehen_1'
    word_id         TEXT NOT NULL REFERENCES de_morph_words(word_id) ON DELETE CASCADE,
    meaning_zh      TEXT NOT NULL,                 -- 例如: '起床'
    tag             TEXT NOT NULL CHECK (tag IN ('daily', 'business', 'formal', 'written', 'figurative', 'literal')),
    is_literal      BOOLEAN NOT NULL DEFAULT false,-- true = 字面物理/空間意義, false = 抽象延伸意義
    sentence_de     TEXT NOT NULL,                 -- 自然現代德語例句
    sentence_zh     TEXT NOT NULL,                 -- 繁體中文翻譯
    is_read         BOOLEAN NOT NULL DEFAULT false,-- true = 已讀 / 已人工確認例句沒問題
    is_mastered     BOOLEAN NOT NULL DEFAULT false,-- true = 已熟悉，預設可隱藏
    sort_order      INT NOT NULL DEFAULT 0,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_de_morph_senses_word_id     ON de_morph_senses (word_id);
CREATE INDEX IF NOT EXISTS idx_de_morph_senses_tag         ON de_morph_senses (tag);
CREATE INDEX IF NOT EXISTS idx_de_morph_senses_literal     ON de_morph_senses (is_literal);
CREATE INDEX IF NOT EXISTS idx_de_morph_senses_is_read     ON de_morph_senses (is_read);
CREATE INDEX IF NOT EXISTS idx_de_morph_senses_is_mastered ON de_morph_senses (is_mastered);

-- 4. 自動化種子清單表 (給 GitHub Actions Cron 追蹤進度)
CREATE TABLE IF NOT EXISTS de_morph_seeds (
    id              BIGSERIAL PRIMARY KEY,
    type            TEXT NOT NULL CHECK (type IN ('prefix', 'root', 'suffix')),
    value           TEXT NOT NULL,                 -- 例如: 'stehen', 'auf', 'weise'
    status          TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'processing', 'done', 'error')),
    priority        INT NOT NULL DEFAULT 100,      -- 數字越小越優先處理
    last_error      TEXT,                          -- 若呼叫 LLM 失敗可記錄原因
    processed_at    TIMESTAMPTZ,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (type, value)
);

CREATE INDEX IF NOT EXISTS idx_de_morph_seeds_status_priority ON de_morph_seeds (status, priority, id);

-- 5. 綁定 updated_at Triggers
DROP TRIGGER IF EXISTS trg_de_morph_affixes_updated_at ON de_morph_affixes;
CREATE TRIGGER trg_de_morph_affixes_updated_at
    BEFORE UPDATE ON de_morph_affixes
    FOR EACH ROW EXECUTE FUNCTION de_morph_set_updated_at();

DROP TRIGGER IF EXISTS trg_de_morph_words_updated_at ON de_morph_words;
CREATE TRIGGER trg_de_morph_words_updated_at
    BEFORE UPDATE ON de_morph_words
    FOR EACH ROW EXECUTE FUNCTION de_morph_set_updated_at();

DROP TRIGGER IF EXISTS trg_de_morph_senses_updated_at ON de_morph_senses;
CREATE TRIGGER trg_de_morph_senses_updated_at
    BEFORE UPDATE ON de_morph_senses
    FOR EACH ROW EXECUTE FUNCTION de_morph_set_updated_at();

DROP TRIGGER IF EXISTS trg_de_morph_seeds_updated_at ON de_morph_seeds;
CREATE TRIGGER trg_de_morph_seeds_updated_at
    BEFORE UPDATE ON de_morph_seeds
    FOR EACH ROW EXECUTE FUNCTION de_morph_set_updated_at();

-- =====================================================================
-- Row-Level Security (RLS) 設定
-- =====================================================================
ALTER TABLE de_morph_affixes ENABLE ROW LEVEL SECURITY;
ALTER TABLE de_morph_words   ENABLE ROW LEVEL SECURITY;
ALTER TABLE de_morph_senses  ENABLE ROW LEVEL SECURITY;
ALTER TABLE de_morph_seeds   ENABLE ROW LEVEL SECURITY;

-- 注意：以下為「個人單機/內部原型」快速測試用 Policy（允許前端用 anon key 讀寫）
-- 若你的 App 有部署在公開網址，建議改用 Supabase Auth 登入，並將 USING/WITH CHECK 改為 auth.role() = 'authenticated'
CREATE POLICY "de_morph_affixes_read" ON de_morph_affixes FOR SELECT USING (true);
CREATE POLICY "de_morph_words_read"   ON de_morph_words   FOR SELECT USING (true);
CREATE POLICY "de_morph_senses_read"  ON de_morph_senses  FOR SELECT USING (true);
CREATE POLICY "de_morph_senses_update" ON de_morph_senses FOR UPDATE USING (true) WITH CHECK (true);

-- de_morph_seeds 只給 GitHub Actions 使用 service_role_key 操作，不需開放前端 policy
