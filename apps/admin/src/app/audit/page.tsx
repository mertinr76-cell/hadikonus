"use client";

import { useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import { AdminShell } from "@/components/AdminShell";
import { AuditRow, requireSuperAdmin } from "@/lib/admin";
import { createClient } from "@/lib/supabase/client";

export default function AuditPage() {
  const router = useRouter();
  const [name, setName] = useState("…");
  const [rows, setRows] = useState<AuditRow[]>([]);

  useEffect(() => {
    void (async () => {
      const { profile } = await requireSuperAdmin();
      if (!profile || profile.role !== "super_admin") {
        router.replace("/login");
        return;
      }
      setName(profile.display_name);
      const supabase = createClient();
      const { data } = await supabase
        .from("admin_audit_log")
        .select("id, actor_id, action, target_type, target_id, metadata, created_at")
        .order("created_at", { ascending: false })
        .limit(100);
      setRows((data as AuditRow[]) ?? []);
    })();
  }, [router]);

  return (
    <AdminShell displayName={name}>
      <h2>İşlem günlüğü</h2>
      <div className="card">
        <table>
          <thead>
            <tr>
              <th>Zaman</th>
              <th>İşlem</th>
              <th>Hedef</th>
              <th>Detay</th>
            </tr>
          </thead>
          <tbody>
            {rows.map((row) => (
              <tr key={row.id}>
                <td>{new Date(row.created_at).toLocaleString("tr-TR")}</td>
                <td>{row.action}</td>
                <td>
                  {row.target_type}
                  {row.target_id ? (
                    <div className="muted">{row.target_id.slice(0, 8)}</div>
                  ) : null}
                </td>
                <td>
                  <code>{JSON.stringify(row.metadata ?? {})}</code>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
        {rows.length === 0 ? (
          <p className="muted">Henüz kayıt yok.</p>
        ) : null}
      </div>
    </AdminShell>
  );
}
