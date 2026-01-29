-- ============================================
-- 快速诊断脚本（修复版）
-- 一次性检查所有关键环节
-- ============================================

-- 0️⃣ 首先查看 pg_net 表结构（用于调试）
SELECT '=== 0. 查看 net.http_request_queue 表结构 ===' AS step;
SELECT column_name, data_type 
FROM information_schema.columns 
WHERE table_schema = 'net' 
  AND table_name = 'http_request_queue'
ORDER BY ordinal_position;

-- 1️⃣ 检查最新的 capsule 记录状态
SELECT '=== 1. 最新 Capsule 记录 ===' AS step;
SELECT 
  id, 
  LEFT(content, 30) || '...' AS content_preview,
  mood, 
  is_analyzed, 
  COALESCE(LEFT(tags, 30), 'NULL') AS tags_preview,
  COALESCE(LEFT(summary, 40), 'NULL') AS summary_preview,
  sentiment_score,
  created_at
FROM capsules
ORDER BY created_at DESC
LIMIT 3;

-- 2️⃣ 检查触发器是否存在
SELECT '=== 2. 触发器状态 ===' AS step;
SELECT 
  trigger_name, 
  event_manipulation, 
  event_object_table,
  action_timing
FROM information_schema.triggers 
WHERE trigger_name = 'on_capsule_insert';

-- 3️⃣ 检查 pg_net 扩展
SELECT '=== 3. pg_net 扩展状态 ===' AS step;
SELECT 
  extname AS extension_name,
  extversion AS version
FROM pg_extension 
WHERE extname = 'pg_net';

-- 4️⃣ 查看最近的 HTTP 请求日志（最关键！）
-- 注意：根据 pg_net 版本不同，字段名可能不同
-- 常见字段名：id, url, method, headers, body, timeout_milliseconds, created_at
SELECT '=== 4. HTTP 请求日志（最近 5 条）===' AS step;

-- 方案 A：如果表存在，显示所有记录
SELECT * 
FROM net.http_request_queue
ORDER BY id DESC
LIMIT 5;

-- 5️⃣ 统计分析状态
SELECT '=== 5. 分析状态统计 ===' AS step;
SELECT 
  COALESCE(is_analyzed::text, 'NULL') AS is_analyzed,
  COUNT(*) AS count
FROM capsules
GROUP BY is_analyzed;

-- ============================================
-- 诊断结果解读
-- ============================================

/*
📊 如何解读结果：

0. 表结构
   - 查看 net.http_request_queue 的实际字段名
   - 如果表不存在，说明 pg_net 扩展未正确安装

1. 最新 Capsule 记录
   - is_analyzed = false/NULL → Edge Function 未成功更新
   - is_analyzed = true → 分析已完成，检查前端刷新

2. 触发器状态
   - 有记录 → 触发器存在 ✅
   - 无记录 → 需要执行 create-webhook-trigger-fixed.sql

3. pg_net 扩展
   - 有记录 → 扩展已启用 ✅
   - 无记录 → 执行 CREATE EXTENSION pg_net;

4. HTTP 请求日志 ⭐ 最重要！
   - 有记录 → 触发器已发送请求，查看请求详情
   - 无记录 → 触发器未被触发或 pg_net 未正确配置

5. 分析状态统计
   - 大量 false/NULL → 系统性问题，检查触发器和 Edge Function
   - 部分 true → 间歇性问题，可能是 API 限流或网络问题

⚠️ 注意：
Supabase 的 pg_net 扩展可能不会保留历史请求记录，
http_request_queue 可能只显示正在排队的请求。
已完成的请求可能会被自动清除。

如果 http_request_queue 为空，不一定代表没有发送请求，
可能是请求已经完成并被清除了。

更可靠的方法是：
1. 查看 Edge Function 日志
2. 手动插入测试数据，立即查询 http_request_queue
*/
