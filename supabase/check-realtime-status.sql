-- 检查 capsules 表的 Realtime 状态

-- 查看哪些表启用了 Realtime
SELECT 
    schemaname,
    tablename
FROM 
    pg_publication_tables
WHERE 
    pubname = 'supabase_realtime'
    AND tablename = 'capsules';

-- 如果返回空结果，说明 Realtime 未启用
-- 如果返回 1 行，说明 Realtime 已启用
