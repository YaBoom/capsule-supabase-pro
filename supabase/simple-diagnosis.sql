-- ============================================
-- 简化诊断脚本
-- 逐步执行，避免字段错误
-- ============================================

-- 步骤 1: 检查最新的 capsule 记录
-- 复制下面的 SQL 单独执行
SELECT 
  id, 
  content,
  mood, 
  is_analyzed, 
  tags,
  summary,
  sentiment_score,
  created_at
FROM capsules
ORDER BY created_at DESC
LIMIT 3;

-- 步骤 2: 检查触发器
-- 复制下面的 SQL 单独执行
SELECT 
  trigger_name, 
  event_manipulation, 
  event_object_table
FROM information_schema.triggers 
WHERE trigger_name = 'on_capsule_insert';

-- 步骤 3: 检查 pg_net 扩展
-- 复制下面的 SQL 单独执行
SELECT * FROM pg_extension WHERE extname = 'pg_net';

-- 步骤 4: 查看 pg_net 表结构（先看看有哪些字段）
-- 复制下面的 SQL 单独执行
SELECT column_name, data_type 
FROM information_schema.columns 
WHERE table_schema = 'net' 
  AND table_name = 'http_request_queue';

-- 步骤 5: 查看 HTTP 请求队列（使用 * 避免字段名错误）
-- 复制下面的 SQL 单独执行
SELECT * FROM net.http_request_queue LIMIT 10;

-- 步骤 6: 统计分析状态
-- 复制下面的 SQL 单独执行
SELECT 
  is_analyzed,
  COUNT(*) AS count
FROM capsules
GROUP BY is_analyzed;
