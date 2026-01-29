import type { Metadata } from 'next';
import './globals.css';

export const metadata: Metadata = {
  title: '情绪胶囊',
  description: '记录你的每一个情绪瞬间',
};

export default function RootLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return (
    <html lang="zh-CN">
      <body>{children}</body>
    </html>
  );
}
