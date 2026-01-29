# 如何找到正确的 Anon Key

## 📍 正确的位置

你当前在：**JWT Keys** 页面 ❌

你需要去：**API** 页面 ✅

---

## 🎯 正确的步骤

### 步骤 1: 进入 API 设置页面

1. 在 Supabase Dashboard 左侧菜单
2. 点击 **⚙️ Project Settings**（齿轮图标）
3. 在左侧菜单中找到 **API**（不是 JWT Keys）
4. 点击 **API**

---

### 步骤 2: 找到 Project API keys

在 API 页面中，你会看到一个名为 **Project API keys** 的部分，包含以下内容：

```
Project URL
https://ajtmkhktgzppgrqwttmi.supabase.co

Project API keys
┌─────────────────────────────────────────────────────────────┐
│ anon                                                        │
│ public                                                      │
│ eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBh...  │ ← 这个！
│                                                             │
│ [Copy] [Reveal]                                             │
└─────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────┐
│ service_role                                                │
│ secret                                                      │
│ eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBh...  │
│                                                             │
│ [Copy] [Reveal]                                             │
└─────────────────────────────────────────────────────────────┘
```

---

### 步骤 3: 复制 anon / public key

- 找到标记为 **anon** 或 **public** 的 key
- 点击 **Reveal** 按钮显示完整的 key
- 点击 **Copy** 按钮复制
- 这个 key 应该以 `eyJ` 开头，长度约 200+ 字符

---

## 🚫 不要使用的内容

❌ **JWT Secret**（你当前看到的页面）
- 这是用于签名 JWT 的密钥
- 格式：`4D84F4C4-B898-45A1-9B2E-1E1T14F9D28`
- 不能用于 API 请求

❌ **Publishable Key**
- 格式：`sb_publishable_...`
- 这是旧版本的 key，已不再使用

---

## ✅ 正确的 Anon Key 格式

```
eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImFqdG1raGt0Z3pwcGdycXd0dG1pIiwicm9sZSI6ImFub24iLCJpYXQiOjE3Mzc5NTI3NTcsImV4cCI6MjA1MzUyODc1N30.XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX
```

- 以 `eyJ` 开头
- 包含三个部分，用 `.` 分隔
- 长度约 200-300 字符
- 这是一个 JWT token

---

## 📸 参考图片

你应该看到类似这样的页面：

![Supabase API Keys 页面示例](C:/Users/Administrator/.gemini/antigravity/brain/d09fec1c-977f-4e3f-883c-4094ee293fb3/uploaded_media_1769574716226.png)

**注意：** 你当前在 **JWT Keys** 页面，需要切换到 **API** 页面。

---

## ⏭️ 下一步

1. 在左侧菜单找到 **API**（在 JWT Keys 上面或下面）
2. 点击进入 API 页面
3. 找到 **Project API keys** 部分
4. 复制 **anon** / **public** key
5. 告诉我你找到了，我会帮你更新配置
