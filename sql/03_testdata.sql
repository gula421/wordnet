

-- =====================================================================
-- 範例測試資料 (Seed Data)
-- =====================================================================
INSERT INTO de_morph_affixes (id, affix, type, separable, core_meaning_zh, description_zh) VALUES
('pre_auf', 'auf', 'prefix', true, '向上、打開、放到上面、結束／徹底', '空間上常帶有由下往上或開啟的畫面感，抽象延伸常表示完成或開始。'),
('pre_ab', 'ab', 'prefix', true, '離開、往下、減少、取消', '表示脫離原本的位置、由上往下，或從名單／行程中移除。'),
('pre_ver', 'ver', 'prefix', false, '錯誤、轉變、消耗完、加強', '不可分離前綴，常表示狀態改變（變好/變壞）或把事情做錯。'),
('pre_be', 'be', 'prefix', false, '使及物化、覆蓋、針對', '不可分離前綴，常把原本的不及物動詞變成直接接受詞。'),
('pre_ent', 'ent', 'prefix', false, '脫離、去除、產生', '常帶有「從某個狀態走出來」的意象，有時衍生為「形成、產生」。'),
('pre_un', 'un', 'prefix', NULL, '不、無、反義', '最常見的否定前綴。'),
('suf_weise', 'weise', 'suffix', NULL, '以……方式、在……方面', '將名詞或形容詞轉化為副詞，常見於句首表示說話者的角度或頻率。'),
('suf_lich', 'lich', 'suffix', NULL, '具有……性質的、……的', '極高頻的形容詞字尾，類似英文的 -ly / -able。')
ON CONFLICT (id) DO NOTHING;

INSERT INTO de_morph_words (word_id, word, pos, separable, prefixes, root, suffixes) VALUES
('aufstehen', 'aufstehen', 'verb', true, ARRAY['auf'], 'stehen', ARRAY[]::TEXT[]),
('aufmachen', 'aufmachen', 'verb', true, ARRAY['auf'], 'machen', ARRAY[]::TEXT[]),
('aufgeben', 'aufgeben', 'verb', true, ARRAY['auf'], 'geben', ARRAY[]::TEXT[]),
('aufhoeren', 'aufhören', 'verb', true, ARRAY['auf'], 'hören', ARRAY[]::TEXT[]),
('verstehen', 'verstehen', 'verb', false, ARRAY['ver'], 'stehen', ARRAY[]::TEXT[]),
('entstehen', 'entstehen', 'verb', false, ARRAY['ent'], 'stehen', ARRAY[]::TEXT[]),
('bestehen', 'bestehen', 'verb', false, ARRAY['be'], 'stehen', ARRAY[]::TEXT[]),
('normalerweise', 'normalerweise', 'adv', NULL, ARRAY[]::TEXT[], 'normal', ARRAY['weise']),
('gluecklicherweise', 'glücklicherweise', 'adv', NULL, ARRAY[]::TEXT[], 'glück', ARRAY['lich', 'weise']),
('moeglich', 'möglich', 'adj', NULL, ARRAY[]::TEXT[], 'mög', ARRAY['lich']),
('unmoeglich', 'unmöglich', 'adj', NULL, ARRAY['un'], 'mög', ARRAY['lich'])
ON CONFLICT (word_id) DO NOTHING;

INSERT INTO de_morph_senses (id, word_id, meaning_zh, tag, is_literal, sentence_de, sentence_zh, is_read, is_mastered, sort_order) VALUES
('aufstehen_1', 'aufstehen', '站起來', 'literal', true, 'Alle stehen auf, als sie den Raum betritt.', '當她走進房間時，大家都站了起來。', false, false, 1),
('aufstehen_2', 'aufstehen', '起床', 'daily', false, 'Ich stehe jeden Tag um 7 Uhr auf.', '我每天七點起床。', true, true, 2),
('aufmachen_1', 'aufmachen', '打開（門、窗、盒子）', 'literal', true, 'Kannst du bitte das Fenster aufmachen?', '你可以麻煩把窗戶打開嗎？', false, false, 1),
('aufgeben_1', 'aufgeben', '寄出（信件、包裹）；託運', 'literal', true, 'Ich muss dieses Paket noch bei der Post aufgeben.', '我還得去郵局把這個包裹寄出去。', false, false, 1),
('aufgeben_2', 'aufgeben', '放棄', 'daily', false, 'Gib nicht so schnell auf!', '別這麼快就放棄！', false, false, 2),
('aufhoeren_1', 'aufhören', '停止', 'daily', false, 'Es hat endlich aufgehört zu regnen.', '終於停雨了。', false, false, 1),
('verstehen_1', 'verstehen', '理解、聽懂', 'daily', false, 'Hast du mich gut verstanden?', '你有聽懂我的意思嗎？', false, false, 1),
('entstehen_1', 'entstehen', '產生、形成', 'written', false, 'Durch den Regen sind viele Pfützen entstanden.', '因為下雨，產生了很多水窪。', false, false, 1),
('bestehen_1', 'bestehen', '通過（考試）', 'daily', false, 'Sie hat die B1-Prüfung mit Bravour bestanden.', '她非常出色地通過了 B1 考試。', false, false, 1),
('bestehen_2', 'bestehen', '由……組成；存在', 'formal', false, 'Das Team besteht aus fünf Personen.', '這個團隊由五個人組成。', false, false, 2),
('normalerweise_1', 'normalerweise', '通常、一般來說', 'daily', false, 'Normalerweise trinke ich morgens nur Tee.', '通常我早上只喝茶。', false, false, 1),
('gluecklicherweise_1', 'glücklicherweise', '幸運地', 'daily', false, 'Glücklicherweise habe ich den Zug noch erwischt.', '幸運的是我還趕上了那班火車。', false, false, 1),
('moeglich_1', 'möglich', '可能的', 'daily', false, 'Ist es möglich, den Termin zu verschieben?', '有可能把預約改期嗎？', false, false, 1),
('unmoeglich_1', 'unmöglich', '不可能的', 'daily', false, 'Das ist heute leider völlig unmöglich.', '這在今天可惜完全不可能。', false, false, 1)
ON CONFLICT (id) DO NOTHING;

-- 先塞幾個範例 seed 進去測試排程
INSERT INTO de_morph_seeds (type, value, status, priority) VALUES
('root', 'gehen', 'pending', 10),
('root', 'nehmen', 'pending', 20),
('root', 'geben', 'pending', 30),
('prefix', 'ab', 'pending', 40),
('prefix', 'ein', 'pending', 50)
ON CONFLICT (type, value) DO NOTHING;