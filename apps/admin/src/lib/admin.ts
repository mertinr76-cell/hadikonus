import { createClient } from "@/lib/supabase/client";

export type ProfileRow = {
  id: string;
  display_name: string;
  username: string | null;
  role: string;
  lucky_id: string | null;
  account_standing: string;
  ban_reason: string | null;
};

export type WalletRow = {
  user_id: string;
  coin_balance: number;
  diamond_balance: number;
};

export type RoomRow = {
  id: string;
  title: string;
  owner_id: string;
  is_active: boolean;
  is_locked: boolean;
  mic_seat_count: number;
};

export type GiftRow = {
  id: string;
  code: string;
  name_tr: string;
  coin_price: number;
  is_fullscreen: boolean;
  is_active: boolean;
  sort_order: number;
};

export type AuditRow = {
  id: string;
  actor_id: string;
  action: string;
  target_type: string;
  target_id: string | null;
  metadata: Record<string, unknown>;
  created_at: string;
};

export async function requireSuperAdmin() {
  const supabase = createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) {
    return { supabase, user: null, profile: null as ProfileRow | null };
  }
  const { data: profile } = await supabase
    .from("profiles")
    .select(
      "id, display_name, username, role, lucky_id, account_standing, ban_reason",
    )
    .eq("id", user.id)
    .maybeSingle();
  return {
    supabase,
    user,
    profile: (profile as ProfileRow | null) ?? null,
  };
}

export function friendlyError(error: unknown) {
  if (error && typeof error === "object" && "message" in error) {
    return String((error as { message: string }).message);
  }
  return String(error);
}
