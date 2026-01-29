# 情绪胶囊应用

基于 Next.js 和 Supabase 的极简情绪记录应用。

## 快速开始

1. 安装依赖：
```bash
npm install
```

2. 配置 Supabase：
   - 复制 `.env.local.example` 为 `.env.local`
   - 填入你的 Supabase 项目信息
   - 在 Supabase SQL Editor 中执行 `supabase-schema.sql` 创建数据表

3. 配置邮件认证：
   - 在 Supabase Dashboard > Authentication > Providers
   - 启用 Email provider
   - 配置邮件模板（可选）

4. 运行开发服务器：
```bash
npm run dev
```

5. 打开 [http://localhost:3000](http://localhost:3000)

## 使用说明

1. 输入邮箱地址
2. 点击"发送登录链接"
3. 检查邮箱，点击登录链接
4. 自动登录并开始使用

## 功能特性

- 🔐 邮箱无密码登录（Magic Link）
- ✍️ 记录想法和心情
- 😊 5 种 emoji 心情选择
- 📝 时间轴展示历史记录
- 🗑️ 删除历史记录
- 👤 用户数据隔离
- 🎨 极简黑白灰设计
- 📱 响应式布局

## 技术栈

- Next.js 14
- React 18
- TypeScript
- Tailwind CSS
- Supabase
- Lucide React Icons
