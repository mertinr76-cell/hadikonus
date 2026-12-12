"use client";

import Link from "next/link";
import { usePathname, useRouter } from "next/navigation";
import { createClient } from "@/lib/supabase/client";

const links = [
  { href: "/dashboard", label: "Özet" },
  { href: "/users", label: "Üyeler" },
  { href: "/bans", label: "Yasaklar" },
  { href: "/rooms", label: "Odalar" },
  { href: "/catalog", label: "Hediye & ürün" },
  { href: "/games", label: "Oyun oranları" },
  { href: "/settings", label: "Ekonomi" },
  { href: "/audit", label: "İşlem günlüğü" },
];

export function AdminShell({
  children,
  displayName,
}: {
  children: React.ReactNode;
  displayName: string;
}) {
  const pathname = usePathname();
  const router = useRouter();

  async function signOut() {
    const supabase = createClient();
    await supabase.auth.signOut();
    router.replace("/login");
  }

  return (
    <div className="shell">
      <aside className="side">
        <h1>HadiKonuş</h1>
        <p>Süper yönetici · {displayName}</p>
        <nav>
          {links.map((link) => (
            <Link
              key={link.href}
              href={link.href}
              className={pathname.startsWith(link.href) ? "active" : undefined}
            >
              {link.label}
            </Link>
          ))}
        </nav>
        <div style={{ marginTop: 28 }}>
          <button className="ghost" onClick={signOut} type="button">
            Çıkış
          </button>
        </div>
      </aside>
      <main className="main">{children}</main>
    </div>
  );
}
