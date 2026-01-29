-- 创建 capsules 表
create table capsules (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references auth.users(id) on delete cascade not null,
  content text not null,
  mood text not null,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- 启用行级安全策略（RLS）
alter table capsules enable row level security;

-- 创建策略：用户只能查看自己的胶囊
create policy "用户只能查看自己的胶囊"
  on capsules for select
  using (auth.uid() = user_id);

-- 创建策略：用户只能创建自己的胶囊
create policy "用户只能创建自己的胶囊"
  on capsules for insert
  with check (auth.uid() = user_id);

-- 创建策略：用户只能删除自己的胶囊
create policy "用户只能删除自己的胶囊"
  on capsules for delete
  using (auth.uid() = user_id);

-- 创建索引以提高查询性能
create index capsules_user_id_idx on capsules (user_id);
create index capsules_created_at_idx on capsules (created_at desc);
