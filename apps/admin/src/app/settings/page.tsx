"use client";

import { FormEvent, useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import { AdminShell } from "@/components/AdminShell";
import { friendlyError, requireSuperAdmin } from "@/lib/admin";
import { createClient } from "@/lib/supabase/client";

export default function SettingsPage() {
  const router = useRouter();
  const [name, setName] = useState("…");
  const [rate, setRate] = useState("0.1");
  const [message, setMessage] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);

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
        .from("economy_settings")
        .select("diamond_to_coin_rate")
        .eq("id", true)
        .maybeSingle();
      if (data?.diamond_to_coin_rate != null) {
        setRate(String(data.diamond_to_coin_rate));
      }
    })();
  }, [router]);

  async function onSave(event: FormEvent) {
    event.preventDefault();
    setError(null);
    setMessage(null);
    try {
      const value = Number(rate);
      if (!Number.isFinite(value) || value <= 0 || value > 1) {
        throw new Error("Kur 0 ile 1 arasında olmalı (örn. 0.1 = 10 elmas → 1 jeton)");
      }
      const supabase = createClient();
      const { error: updateError } = await supabase
        .from("economy_settings")
        .update({ diamond_to_coin_rate: value })
        .eq("id", true);
      if (updateError) throw updateError;
      setMessage("Ekonomi kuru kaydedildi");
    } catch (err) {
      setError(friendlyError(err));
    }
  }

  const diamondsPerCoin =
    Number(rate) > 0 ? Math.round(1 / Number(rate)) : null;

  return (
    <AdminShell displayName={name}>
      <h2>Ekonomi</h2>
      {message ? <p className="ok">{message}</p> : null}
      {error ? <p className="error">{error}</p> : null}
      <form className="card grid" onSubmit={onSave}>
        <p className="muted">
          Elmas → jeton çarpanı. Varsayılan 0.1 yani yaklaşık 10 elmas = 1
          jeton.
        </p>
        <label>
          diamond_to_coin_rate
          <input
            type="number"
            step="0.0001"
            min="0.0001"
            max="1"
            value={rate}
            onChange={(e) => setRate(e.target.value)}
            required
          />
        </label>
        {diamondsPerCoin ? (
          <p className="muted">≈ {diamondsPerCoin} elmas = 1 jeton</p>
        ) : null}
        <button type="submit">Kaydet</button>
      </form>
    </AdminShell>
  );
}
