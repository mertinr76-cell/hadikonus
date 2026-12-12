"use client";

import { FormEvent, useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import { AdminShell } from "@/components/AdminShell";
import { friendlyError, requireSuperAdmin } from "@/lib/admin";
import { createClient } from "@/lib/supabase/client";

type OddsRow = {
  game_code: string;
  house_edge_pct: number;
  instant_crash_rate: number;
  growth_per_sec: number;
  min_stake: number;
  max_stake: number;
  enabled: boolean;
  notes: string;
};

const LABELS: Record<string, string> = {
  plane: "Uçak Oyunu (Aviator)",
  olympus: "Gates of Olympus",
  sweet: "Sweet Bonanza",
  fruit: "Fruit Game",
  greedy: "Greedy Baby",
  jackpot: "JACKPOT",
  sphinx: "SPHINX",
  lucky777: "Lucky 777",
};

export default function GamesOddsPage() {
  const router = useRouter();
  const [name, setName] = useState("…");
  const [rows, setRows] = useState<OddsRow[]>([]);
  const [message, setMessage] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [saving, setSaving] = useState<string | null>(null);

  async function load() {
    const supabase = createClient();
    const { data, error: qErr } = await supabase
      .from("game_odds_settings")
      .select(
        "game_code, house_edge_pct, instant_crash_rate, growth_per_sec, min_stake, max_stake, enabled, notes",
      )
      .order("game_code");
    if (qErr) throw qErr;
    setRows((data as OddsRow[]) ?? []);
  }

  useEffect(() => {
    void (async () => {
      const { profile } = await requireSuperAdmin();
      if (!profile || profile.role !== "super_admin") {
        router.replace("/login");
        return;
      }
      setName(profile.display_name);
      try {
        await load();
      } catch (err) {
        setError(friendlyError(err));
      }
    })();
  }, [router]);

  function patch(code: string, partial: Partial<OddsRow>) {
    setRows((prev) =>
      prev.map((r) => (r.game_code === code ? { ...r, ...partial } : r)),
    );
  }

  async function onSave(event: FormEvent, row: OddsRow) {
    event.preventDefault();
    setError(null);
    setMessage(null);
    setSaving(row.game_code);
    try {
      if (row.house_edge_pct < 0 || row.house_edge_pct > 50) {
        throw new Error("House edge 0–50 arasında olmalı");
      }
      if (row.min_stake < 1 || row.max_stake < row.min_stake) {
        throw new Error("Bahis aralığı geçersiz");
      }
      const supabase = createClient();
      const { error: updateError } = await supabase
        .from("game_odds_settings")
        .update({
          house_edge_pct: row.house_edge_pct,
          instant_crash_rate: row.instant_crash_rate,
          growth_per_sec: row.growth_per_sec,
          min_stake: row.min_stake,
          max_stake: row.max_stake,
          enabled: row.enabled,
          notes: row.notes,
          updated_at: new Date().toISOString(),
        })
        .eq("game_code", row.game_code);
      if (updateError) throw updateError;
      setMessage(`${LABELS[row.game_code] ?? row.game_code} kaydedildi`);
      await load();
    } catch (err) {
      setError(friendlyError(err));
    } finally {
      setSaving(null);
    }
  }

  return (
    <AdminShell displayName={name}>
      <h2>Oyun oranları</h2>
      <p className="muted">
        Uçak oyunu SHA-512 (aviator-verifier) formülü kullanır:{" "}
        <code>(100−edge) / (1−n) / 100</code>. House edge’i artırınca çöküş
        daha erken gelir; düşürünce oyuncu lehine kayar. Instant crash oranı
        anında x1.00 düşüş yüzdesidir.
      </p>
      {message ? <p className="ok">{message}</p> : null}
      {error ? <p className="error">{error}</p> : null}
      {rows.length === 0 && !error ? (
        <p className="muted">Kayıt yok — migration uygulandı mı?</p>
      ) : null}
      <div className="grid" style={{ gap: 16 }}>
        {rows.map((row) => {
          const isPlane = row.game_code === "plane";
          return (
            <form
              key={row.game_code}
              className="card grid"
              onSubmit={(e) => void onSave(e, row)}
            >
              <div
                style={{
                  display: "flex",
                  justifyContent: "space-between",
                  alignItems: "center",
                  gap: 12,
                }}
              >
                <strong>{LABELS[row.game_code] ?? row.game_code}</strong>
                <label style={{ display: "flex", gap: 8, alignItems: "center" }}>
                  <input
                    type="checkbox"
                    checked={row.enabled}
                    onChange={(e) =>
                      patch(row.game_code, { enabled: e.target.checked })
                    }
                  />
                  Açık
                </label>
              </div>
              {isPlane ? (
                <>
                  <label>
                    House edge %
                    <input
                      type="number"
                      step="0.1"
                      min="0"
                      max="50"
                      value={row.house_edge_pct}
                      onChange={(e) =>
                        patch(row.game_code, {
                          house_edge_pct: Number(e.target.value),
                        })
                      }
                      required
                    />
                  </label>
                  <label>
                    Instant crash oranı (0–0.5)
                    <input
                      type="number"
                      step="0.001"
                      min="0"
                      max="0.5"
                      value={row.instant_crash_rate}
                      onChange={(e) =>
                        patch(row.game_code, {
                          instant_crash_rate: Number(e.target.value),
                        })
                      }
                      required
                    />
                  </label>
                  <label>
                    Büyüme / sn (çarpan artışı)
                    <input
                      type="number"
                      step="0.01"
                      min="0.05"
                      max="5"
                      value={row.growth_per_sec}
                      onChange={(e) =>
                        patch(row.game_code, {
                          growth_per_sec: Number(e.target.value),
                        })
                      }
                      required
                    />
                  </label>
                </>
              ) : (
                <>
                  <label>
                    House edge % (slot kazanma bandı ≈ 100−edge)
                    <input
                      type="number"
                      step="0.1"
                      min="0"
                      max="50"
                      value={row.house_edge_pct}
                      onChange={(e) =>
                        patch(row.game_code, {
                          house_edge_pct: Number(e.target.value),
                        })
                      }
                      required
                    />
                  </label>
                  <p className="muted">
                    Olympus / Sweet 6×5 grid; house edge yükseldikçe kazanma
                    oranı düşer. Min/max bahis ve açık/kapalı da geçerli.
                  </p>
                </>
              )}
              <div
                style={{
                  display: "grid",
                  gridTemplateColumns: "1fr 1fr",
                  gap: 12,
                }}
              >
                <label>
                  Min bahis
                  <input
                    type="number"
                    min="1"
                    value={row.min_stake}
                    onChange={(e) =>
                      patch(row.game_code, {
                        min_stake: Number(e.target.value),
                      })
                    }
                    required
                  />
                </label>
                <label>
                  Max bahis
                  <input
                    type="number"
                    min="1"
                    value={row.max_stake}
                    onChange={(e) =>
                      patch(row.game_code, {
                        max_stake: Number(e.target.value),
                      })
                    }
                    required
                  />
                </label>
              </div>
              <label>
                Not
                <input
                  value={row.notes}
                  onChange={(e) =>
                    patch(row.game_code, { notes: e.target.value })
                  }
                />
              </label>
              <button type="submit" disabled={saving === row.game_code}>
                {saving === row.game_code ? "Kaydediliyor…" : "Kaydet"}
              </button>
            </form>
          );
        })}
      </div>
    </AdminShell>
  );
}
