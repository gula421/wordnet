- =====================================================================
-- WortNetz 乾淨 Seed List SQL (寫入 de_morph_seeds)
-- 共 80 筆：24 個核心前綴 + 16 個核心後綴 + 40 個高頻動詞字根
-- =====================================================================

INSERT INTO de_morph_seeds (type, value, status, priority) VALUES
-- 1. 可分離前綴 (Separable Prefixes) - Priority 10
('prefix', 'ab',     'pending', 10),
('prefix', 'an',     'pending', 10),
('prefix', 'auf',    'pending', 10),
('prefix', 'aus',    'pending', 10),
('prefix', 'bei',    'pending', 10),
('prefix', 'ein',    'pending', 10),
('prefix', 'los',    'pending', 10),
('prefix', 'mit',    'pending', 10),
('prefix', 'nach',   'pending', 10),
('prefix', 'vor',    'pending', 10),
('prefix', 'weg',    'pending', 10),
('prefix', 'zu',     'pending', 10),
('prefix', 'zurück', 'pending', 10),

-- 2. 不可分離前綴 (Inseparable Prefixes) - Priority 20
('prefix', 'be',     'pending', 20),
('prefix', 'emp',    'pending', 20),
('prefix', 'ent',    'pending', 20),
('prefix', 'er',     'pending', 20),
('prefix', 'miss',   'pending', 20),
('prefix', 'ver',    'pending', 20),
('prefix', 'zer',    'pending', 20),

-- 3. 兩棲前綴 (Dual Prefixes) - Priority 30
('prefix', 'durch',  'pending', 30),
('prefix', 'über',   'pending', 30),
('prefix', 'um',     'pending', 30),
('prefix', 'unter',  'pending', 30),

-- 4. 核心後綴 (Suffixes) - Priority 40 (形容詞/副詞) & 50 (名詞)
('suffix', 'lich',   'pending', 40),
('suffix', 'ig',     'pending', 40),
('suffix', 'bar',    'pending', 40),
('suffix', 'sam',    'pending', 40),
('suffix', 'haft',   'pending', 40),
('suffix', 'los',    'pending', 40),
('suffix', 'weise',  'pending', 40),
('suffix', 'voll',   'pending', 40),
('suffix', 'arm',    'pending', 40),
('suffix', 'ung',    'pending', 50),
('suffix', 'heit',   'pending', 50),
('suffix', 'keit',   'pending', 50),
('suffix', 'schaft', 'pending', 50),
('suffix', 'tum',    'pending', 50),
('suffix', 'nis',    'pending', 50),
('suffix', 'chen',   'pending', 50),

-- 5. 第一梯隊高頻字根 (Tier 1 Core Roots) - Priority 60
('root', 'gehen',    'pending', 60),
('root', 'kommen',   'pending', 60),
('root', 'stehen',   'pending', 60),
('root', 'geben',    'pending', 60),
('root', 'nehmen',   'pending', 60),
('root', 'machen',   'pending', 60),
('root', 'lassen',   'pending', 60),
('root', 'stellen',  'pending', 60),
('root', 'setzen',   'pending', 60),
('root', 'legen',    'pending', 60),

-- 6. 第二梯隊高頻字根 (Tier 2 Core Roots) - Priority 70
('root', 'ziehen',   'pending', 70),
('root', 'tragen',   'pending', 70),
('root', 'halten',   'pending', 70),
('root', 'fahren',   'pending', 70),
('root', 'fallen',   'pending', 70),
('root', 'laufen',   'pending', 70),
('root', 'bringen',  'pending', 70),
('root', 'fangen',   'pending', 70),
('root', 'binden',   'pending', 70),
('root', 'greifen',  'pending', 70),

-- 7. 第三梯隊高頻字根 (Tier 3 Core Roots) - Priority 80
('root', 'sprechen', 'pending', 80),
('root', 'sagen',    'pending', 80),
('root', 'schreiben','pending', 80),
('root', 'lesen',    'pending', 80),
('root', 'hören',    'pending', 80),
('root', 'sehen',    'pending', 80),
('root', 'denken',   'pending', 80),
('root', 'kennen',   'pending', 80),
('root', 'finden',   'pending', 80),
('root', 'suchen',   'pending', 80),

-- 8. 第四梯隊高頻字根 (Tier 4 Core Roots) - Priority 90
('root', 'schlagen', 'pending', 90),
('root', 'brechen',  'pending', 90),
('root', 'treten',   'pending', 90),
('root', 'werfen',   'pending', 90),
('root', 'schließen','pending', 90),
('root', 'öffnen',   'pending', 90),
('root', 'bauen',    'pending', 90),
('root', 'arbeiten', 'pending', 90),
('root', 'richten',  'pending', 90),
('root', 'teilen',   'pending', 90)
ON CONFLICT (type, value) DO NOTHING;
