"use client";

import { FormEvent, useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import { AdminShell } from "@/components/AdminShell";
import { friendlyError, requireSuperAdmin } from "@/lib/admin";
import { createClient } from "@/lib/supabase/client";

type BanRow = {
  id: string;
  user_id: string | null;
  device_id: string | null;
  scope: string;
  reason: string;
  expires_at: string | null;
  created_at: string;
};

export default function BansPage() {
  const router = useRouter();
  const [name, setName] = useState("…");
  const [rows, setRows] = useState<BanRow[]>([]);
  const [deviceId, setDeviceId] = useState("");
  const [reason, setReason] = useState("Cihaz yasağı");
  const [message, setMessage] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);

  async function load() {
    const supabase = createClient();
    const { data } = await supabase
      .from("bans")
      .select("id, user_id, device_id, scope, reason, expires_at, created_at")
      .is("revoked_at", null)
      .order("created_at", { ascending: false })
      .limit(100);
    setRows((data as BanRow[]) ?? []);
  }

  useEffect(() => {
    void (async () => {
      const { profile } = await requireSuperAdmin();
      if (!profile || profile.role !== "super_admin") {
        router.replace("/login");
        return;
      }
      setName(profile.display_name);
      await load();
    })();
  }, [router]);

  async function onDeviceBan(event: FormEvent) {
    event.preventDefault();
    setError(null);
    setMessage(null);
    try {
      const supabase = createClient();
      const { error: rpcError } = await supabase.rpc("admin_set_ban", {
        p_scope: "device",
        p_reason: reason.trim() || "Cihaz yasağı",
        p_device_id: deviceId.trim(),
      });
      if (rpcError) throw rpcError;
      setMessage("Cihaz yasaklandı");
      setDeviceId("");
      await load();
    } catch (err) {
      setError(friendlyError(err));
    }
  }

  return (
    <AdminShell displayName={name}>
      <h2>Yasaklar</h2>
      {message ? <p className="ok">{message}</p> : null}
      {error ? <p className="error">{error}</p> : null}

      <form className="card row" onSubmit={onDeviceBan}>
        <label>
          Cihaz kimliği
          <input
            value={deviceId}
            onChange={(e) => setDeviceId(e.target.value)}
            placeholder="device_id"
            required
          />
        </label>
        <label>
          Sebep
          <input
            value={reason}
            onChange={(e) => setReason(e.target.value)}
            required
          />
        </label>
        <button type="submit">Cihazı yasakla</button>
      </form>

      <div className="card">
        <h3>Aktif yasaklar</h3>
        <table>
          <thead>
            <tr>
              <th>Kapsam</th>
              <th>Hedef</th>
              <th>Sebep</th>
              <th>Tarih</th>
              <th>İşlem</th>
            </tr>
          </thead>
          <tbody>
            {rows.map((ban) => (
              <tr key={ban.id}>
                <td>{ban.scope}</td>
                <td>
                  {ban.scope === "device"
                    ? ban.device_id
                    : ban.user_id?.slice(0, 8)}
                  <div className="muted">{ban.id.slice(0, 8)}</div>
                </td>
                <td>{ban.reason}</td>
                <td>{new Date(ban.created_at).toLocaleString("tr-TR")}</td>
                <td>
                  <button
                    type="button"
                    className="ghost"
                    onClick={() =>
                      void (async () => {
                        try {
                          const supabase = createClient();
                          const { error: rpcError } = await supabase.rpc(
                            "admin_revoke_ban",
                            { p_ban_id: ban.id },
                          );
                          if (rpcError) throw rpcError;
                          setMessage("Yasak kaldırıldı");
                          await load();
                        } catch (err) {
                          setError(friendlyError(err));
                        }
                      })()
                    }
                  >
                    Kaldır
                  </button>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
        {rows.length === 0 ? (
          <p className="muted">Aktif yasak yok.</p>
        ) : null}
      </div>
    </AdminShell>
  );
}
