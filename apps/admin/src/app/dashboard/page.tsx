"use client";

import { useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import { AdminShell } from "@/components/AdminShell";
import { requireSuperAdmin } from "@/lib/admin";

export default function DashboardPage() {
  const router = useRouter();
  const [name, setName] = useState("…");
  const [stats, setStats] = useState({
    users: 0,
    rooms: 0,
    gifts: 0,
    bans: 0,
  });

  useEffect(() => {
    void (async () => {
      const { supabase, profile } = await requireSuperAdmin();
      if (!profile || profile.role !== "super_admin") {
        router.replace("/login");
        return;
      }
      setName(profile.display_name);
      const [users, rooms, gifts, bans] = await Promise.all([
        supabase.from("profiles").select("id", { count: "exact", head: true }),
        supabase
          .from("rooms")
          .select("id", { count: "exact", head: true })
          .eq("is_active", true),
        supabase
          .from("gifts")
          .select("id", { count: "exact", head: true })
          .eq("is_active", true),
        supabase
          .from("bans")
          .select("id", { count: "exact", head: true })
          .is("revoked_at", null),
      ]);
      setStats({
        users: users.count ?? 0,
        rooms: rooms.count ?? 0,
        gifts: gifts.count ?? 0,
        bans: bans.count ?? 0,
      });
    })();
  }, [router]);

  return (
    <AdminShell displayName={name}>
      <h2>Özet</h2>
      <div className="row">
        <div className="card">
          <div className="muted">Üye</div>
          <strong style={{ fontSize: "1.8rem" }}>{stats.users}</strong>
        </div>
        <div className="card">
          <div className="muted">Açık oda</div>
          <strong style={{ fontSize: "1.8rem" }}>{stats.rooms}</strong>
        </div>
        <div className="card">
          <div className="muted">Aktif hediye</div>
          <strong style={{ fontSize: "1.8rem" }}>{stats.gifts}</strong>
        </div>
        <div className="card">
          <div className="muted">Aktif yasak</div>
          <strong style={{ fontSize: "1.8rem" }}>{stats.bans}</strong>
        </div>
      </div>
      <div className="card">
        <p>
          Bu panel telefon uygulamasına gizli anahtar koymaz. İşlemler senin
          süper yönetici oturumun ve veritabanı fonksiyonlarıyla yapılır.
        </p>
      </div>
    </AdminShell>
  );
}
