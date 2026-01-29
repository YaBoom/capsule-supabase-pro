'use client';

import Dashboard from '@/components/Dashboard';
import { createClient } from '@/lib/supabase';
import { useEffect, useState } from 'react';
import { useRouter } from 'next/navigation';
import type { User } from '@supabase/supabase-js';

// 在组件外部创建客户端实例
const supabase = createClient();

export default function Home() {
  const [user, setUser] = useState<User | null>(null);
  const [loading, setLoading] = useState(true);
  const router = useRouter();

  useEffect(() => {
    const checkUser = async () => {
      try {
        const {
          data: { user },
        } = await supabase.auth.getUser();

        if (!user) {
          router.push('/login');
        } else {
          setUser(user);
        }
      } catch (error: any) {
        // 如果是无会话错误，不打印错误日志，直接跳转
        const isSessionMissing = error?.message?.includes('Auth session missing') || error?.name === 'AuthSessionMissingError';

        if (!isSessionMissing) {
          console.error('获取用户失败:', error);
        }
        router.push('/login');
      } finally {
        setLoading(false);
      }
    };

    checkUser();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  if (loading) {
    return (
      <main className="min-h-screen bg-gray-50 flex items-center justify-center">
        <div className="text-center">
          <div className="inline-block h-8 w-8 animate-spin rounded-full border-4 border-solid border-gray-900 border-r-transparent"></div>
          <p className="mt-4 text-gray-600">加载中...</p>
        </div>
      </main>
    );
  }

  if (!user) {
    return null;
  }

  return (
    <main className="min-h-screen bg-gray-50">
      <Dashboard user={user} />
    </main>
  );
}
