"use client";

import { FormEvent, useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import { AdminShell } from "@/components/AdminShell";
import {
  ProfileRow,
  WalletRow,
  friendlyError,
  requireSuperAdmin,
} from "@/lib/admin";
import { createClient } from "@/lib/supabase/client";

export default function UsersPage() {
  const router = useRouter();
  const [name, setName] = useState("…");
  const [query, setQuery] = useState("");
  const [rows, setRows] = useState<ProfileRow[]>([]);
  const [wallets, setWallets] = useState<Record<string, WalletRow>>({});
  const [message, setMessage] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);

  async function load(search = query) {
    const supabase = createClient();
    let request = supabase
      .from("profiles")
      .select(
        "id, display_name, username, role, lucky_id, account_standing, ban_reason",
      )
      .order("display_name")
      .limit(40);
    const q = search.trim();
    if (q) {
      request = request.or(
        `display_name.ilike.%${q}%,username.ilike.%${q}%,lucky_id.ilike.%${q}%`,
      );
    }
    const { data } = await request;
    const profiles = (data as ProfileRow[]) ?? [];
    setRows(profiles);
    if (profiles.length) {
      const { data: walletRows } = await supabase
        .from("wallets")
        .select("user_id, coin_balance, diamond_balance")
        .in(
          "user_id",
          profiles.map((p) => p.id),
        );
      const map: Record<string, WalletRow> = {};
      for (const wallet of (walletRows as WalletRow[]) ?? []) {
        map[wallet.user_id] = wallet;
      }
      setWallets(map);
    } else {
      setWallets({});
    }
  }

  useEffect(() => {
    void (async () => {
      const { profile } = await requireSuperAdmin();
      if (!profile || profile.role !== "super_admin") {
        router.replace("/login");
        return;
      }
      setName(profile.display_name);
      await load("");
    })();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [router]);

  async function runAction(
    label: string,
    action: () => Promise<unknown>,
  ) {
    setError(null);
    setMessage(null);
    try {
      await action();
      setMessage(label);
      await load();
    } catch (err) {
      setError(friendlyError(err));
    }
  }

  return (
    <AdminShell displayName={name}>
      <h2>Üyeler</h2>
      <div className="card row">
        <label>
          Ara
          <input
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            placeholder="ad / kullanıcı / özel no"
          />
        </label>
        <button type="button" onClick={() => void load()}>
          Getir
        </button>
      </div>
      {message ? <p className="ok">{message}</p> : null}
      {error ? <p className="error">{error}</p> : null}
      <div className="card">
        <table>
          <thead>
            <tr>
              <th>Üye</th>
              <th>Bakiye</th>
              <th>Durum</th>
              <th>İşlem</th>
            </tr>
          </thead>
          <tbody>
            {rows.map((row) => {
              const wallet = wallets[row.id];
              return (
                <tr key={row.id}>
                  <td>
                    <strong>{row.display_name}</strong>
                    <div className="muted">
                      {row.username ? `@${row.username}` : row.id.slice(0, 8)}
                      {row.lucky_id ? ` · ${row.lucky_id}` : ""}
                    </div>
                  </td>
                  <td>
                    {wallet
                      ? `${wallet.coin_balance} jeton / ${wallet.diamond_balance} elmas`
                      : "—"}
                  </td>
                  <td>
                    {row.role}
                    <div className="muted">{row.account_standing}</div>
                  </td>
                  <td>
                    <div className="row">
                      <button
                        type="button"
                        className="secondary"
                        onClick={() =>
                          void runAction("Jeton eklendi", async () => {
                            const amount = Number(
                              prompt("Eklenecek jeton (+/-)", "100"),
                            );
                            if (!Number.isFinite(amount) || amount === 0) {
                              throw new Error("Geçerli miktar yaz");
                            }
                            const supabase = createClient();
                            const { error } = await supabase.rpc(
                              "admin_adjust_wallet",
                              {
                                p_user_id: row.id,
                                p_currency: "coin",
                                p_amount: amount,
                                p_note: "panel",
                              },
                            );
                            if (error) throw error;
                          })
                        }
                      >
                        Jeton
                      </button>
                      <button
                        type="button"
                        onClick={() =>
                          void runAction("Soylu atandı", async () => {
                            const code =
                              prompt("Soylu kodu (orn. knight)", "knight") ??
                              "";
                            const days = Number(prompt("Kaç gün?", "30"));
                            const supabase = createClient();
                            const { error } = await supabase.rpc(
                              "admin_set_noble",
                              {
                                p_user_id: row.id,
                                p_tier_code: code,
                                p_days: days,
                              },
                            );
                            if (error) throw error;
                          })
                        }
                      >
                        Soylu
                      </button>
                      <button
                        type="button"
                        onClick={() =>
                          void runAction("Özel numara kaydedildi", async () => {
                            const lucky =
                              prompt("Özel numara", row.lucky_id ?? "") ?? "";
                            const supabase = createClient();
                            const { error } = await supabase.rpc(
                              "admin_set_lucky_id",
                              {
                                p_user_id: row.id,
                                p_lucky_id: lucky,
                              },
                            );
                            if (error) throw error;
                          })
                        }
                      >
                        Özel no
                      </button>
                      <button
                        type="button"
                        className="ghost"
                        onClick={() =>
                          void runAction("Hesap yasaklandı", async () => {
                            const reason =
                              prompt("Sebep", "Yönetici yasağı") ?? "";
                            const supabase = createClient();
                            const { error } = await supabase.rpc(
                              "admin_set_ban",
                              {
                                p_scope: "account",
                                p_reason: reason,
                                p_user_id: row.id,
                              },
                            );
                            if (error) throw error;
                          })
                        }
                      >
                        Yasakla
                      </button>
                    </div>
                  </td>
                </tr>
              );
            })}
          </tbody>
        </table>
      </div>
      <BanRevokeForm
        onDone={() => {
          setMessage("Yasak kaldırıldı");
          void load();
        }}
        onError={setError}
      />
    </AdminShell>
  );
}

function BanRevokeForm({
  onDone,
  onError,
}: {
  onDone: () => void;
  onError: (value: string) => void;
}) {
  const [banId, setBanId] = useState("");

  async function onSubmit(event: FormEvent) {
    event.preventDefault();
    try {
      const supabase = createClient();
      const { error } = await supabase.rpc("admin_revoke_ban", {
        p_ban_id: banId.trim(),
      });
      if (error) throw error;
      setBanId("");
      onDone();
    } catch (err) {
      onError(friendlyError(err));
    }
  }

  return (
    <form className="card row" onSubmit={onSubmit}>
      <label>
        Yasak ID kaldır
        <input
          value={banId}
          onChange={(e) => setBanId(e.target.value)}
          placeholder="ban uuid"
        />
      </label>
      <button type="submit" className="secondary">
        Yasağı kaldır
      </button>
    </form>
  );
}
