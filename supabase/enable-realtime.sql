-- 启用 capsules 表的 Realtime 功能
-- 这样前端才能通过 Realtime 订阅监听数据库变化

-- 1. 启用表的 replication（Realtime 必需）
alter publication supabase_realtime add table capsules;

-- 2. 验证是否启用成功
-- 在 Supabase Dashboard 中也可以手动启用：
-- Database > Replication > 找到 capsules 表 > 启用 Realtime
