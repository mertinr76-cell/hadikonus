"use client";

import { useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import { AdminShell } from "@/components/AdminShell";
import { RoomRow, friendlyError, requireSuperAdmin } from "@/lib/admin";
import { createClient } from "@/lib/supabase/client";

export default function RoomsPage() {
  const router = useRouter();
  const [name, setName] = useState("…");
  const [rows, setRows] = useState<RoomRow[]>([]);
  const [message, setMessage] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);

  async function load() {
    const supabase = createClient();
    const { data } = await supabase
      .from("rooms")
      .select("id, title, owner_id, is_active, is_locked, mic_seat_count")
      .order("created_at", { ascending: false })
      .limit(50);
    setRows((data as RoomRow[]) ?? []);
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

  return (
    <AdminShell displayName={name}>
      <h2>Odalar</h2>
      {message ? <p className="ok">{message}</p> : null}
      {error ? <p className="error">{error}</p> : null}
      <div className="card">
        <table>
          <thead>
            <tr>
              <th>Başlık</th>
              <th>Koltuk</th>
              <th>Durum</th>
              <th>İşlem</th>
            </tr>
          </thead>
          <tbody>
            {rows.map((room) => (
              <tr key={room.id}>
                <td>
                  <strong>{room.title}</strong>
                  <div className="muted">{room.id.slice(0, 8)}</div>
                </td>
                <td>{room.mic_seat_count}</td>
                <td>
                  {room.is_active ? "Açık" : "Kapalı"}
                  {room.is_locked ? " · kilitli" : ""}
                </td>
                <td>
                  {room.is_active ? (
                    <button
                      type="button"
                      className="ghost"
                      onClick={() =>
                        void (async () => {
                          setError(null);
                          setMessage(null);
                          try {
                            const supabase = createClient();
                            const { error: rpcError } = await supabase.rpc(
                              "close_room",
                              { p_room_id: room.id },
                            );
                            if (rpcError) throw rpcError;
                            setMessage("Oda kapatıldı");
                            await load();
                          } catch (err) {
                            setError(friendlyError(err));
                          }
                        })()
                      }
                    >
                      Kapat
                    </button>
                  ) : (
                    <span className="muted">—</span>
                  )}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </AdminShell>
  );
}
