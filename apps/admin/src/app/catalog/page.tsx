"use client";

import { FormEvent, useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import { AdminShell } from "@/components/AdminShell";
import { GiftRow, friendlyError, requireSuperAdmin } from "@/lib/admin";
import { createClient } from "@/lib/supabase/client";

type ProductRow = {
  id: string;
  code: string;
  kind: string;
  name_tr: string;
  coin_price: number;
  diamond_price: number;
  is_active: boolean;
  sort_order: number;
};

const productKinds = [
  "bubble",
  "frame",
  "entrance",
  "room_theme",
  "lucky_id",
] as const;

export default function CatalogPage() {
  const router = useRouter();
  const [name, setName] = useState("…");
  const [gifts, setGifts] = useState<GiftRow[]>([]);
  const [products, setProducts] = useState<ProductRow[]>([]);
  const [message, setMessage] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [giftForm, setGiftForm] = useState({
    code: "",
    name_tr: "",
    name_en: "",
    coin_price: "50",
    is_fullscreen: false,
  });
  const [productForm, setProductForm] = useState({
    code: "",
    kind: "bubble",
    name_tr: "",
    name_en: "",
    coin_price: "100",
    diamond_price: "0",
    lucky_id: "",
  });

  async function load() {
    const supabase = createClient();
    const [{ data: giftRows }, { data: productRows }] = await Promise.all([
      supabase
        .from("gifts")
        .select(
          "id, code, name_tr, coin_price, is_fullscreen, is_active, sort_order",
        )
        .order("sort_order"),
      supabase
        .from("products")
        .select(
          "id, code, kind, name_tr, coin_price, diamond_price, is_active, sort_order",
        )
        .order("sort_order"),
    ]);
    setGifts((giftRows as GiftRow[]) ?? []);
    setProducts((productRows as ProductRow[]) ?? []);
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

  async function onCreateGift(event: FormEvent) {
    event.preventDefault();
    setError(null);
    setMessage(null);
    try {
      const supabase = createClient();
      const { error: insertError } = await supabase.from("gifts").insert({
        code: giftForm.code.trim(),
        name_tr: giftForm.name_tr.trim(),
        name_en: giftForm.name_en.trim() || giftForm.name_tr.trim(),
        coin_price: Number(giftForm.coin_price),
        is_fullscreen: giftForm.is_fullscreen,
        is_active: true,
        sort_order: gifts.length + 1,
      });
      if (insertError) throw insertError;
      setMessage("Hediye eklendi");
      setGiftForm({
        code: "",
        name_tr: "",
        name_en: "",
        coin_price: "50",
        is_fullscreen: false,
      });
      await load();
    } catch (err) {
      setError(friendlyError(err));
    }
  }

  async function onCreateProduct(event: FormEvent) {
    event.preventDefault();
    setError(null);
    setMessage(null);
    try {
      const supabase = createClient();
      const payload: Record<string, unknown> = {
        code: productForm.code.trim(),
        kind: productForm.kind,
        name_tr: productForm.name_tr.trim(),
        name_en: productForm.name_en.trim() || productForm.name_tr.trim(),
        coin_price: Number(productForm.coin_price),
        diamond_price: Number(productForm.diamond_price),
        is_active: true,
        sort_order: products.length + 1,
      };
      if (productForm.kind === "lucky_id") {
        payload.lucky_id = productForm.lucky_id.trim();
      }
      const { error: insertError } = await supabase
        .from("products")
        .insert(payload);
      if (insertError) throw insertError;
      setMessage("Ürün eklendi");
      setProductForm({
        code: "",
        kind: "bubble",
        name_tr: "",
        name_en: "",
        coin_price: "100",
        diamond_price: "0",
        lucky_id: "",
      });
      await load();
    } catch (err) {
      setError(friendlyError(err));
    }
  }

  return (
    <AdminShell displayName={name}>
      <h2>Hediye & ürün</h2>
      {message ? <p className="ok">{message}</p> : null}
      {error ? <p className="error">{error}</p> : null}

      <form className="card grid" onSubmit={onCreateGift}>
        <h3>Yeni hediye</h3>
        <div className="row">
          <label>
            Kod
            <input
              value={giftForm.code}
              onChange={(e) =>
                setGiftForm({ ...giftForm, code: e.target.value })
              }
              required
            />
          </label>
          <label>
            Türkçe ad
            <input
              value={giftForm.name_tr}
              onChange={(e) =>
                setGiftForm({ ...giftForm, name_tr: e.target.value })
              }
              required
            />
          </label>
          <label>
            İngilizce ad
            <input
              value={giftForm.name_en}
              onChange={(e) =>
                setGiftForm({ ...giftForm, name_en: e.target.value })
              }
            />
          </label>
          <label>
            Jeton fiyatı
            <input
              type="number"
              min={1}
              value={giftForm.coin_price}
              onChange={(e) =>
                setGiftForm({ ...giftForm, coin_price: e.target.value })
              }
              required
            />
          </label>
          <label>
            Tam ekran
            <select
              value={giftForm.is_fullscreen ? "1" : "0"}
              onChange={(e) =>
                setGiftForm({
                  ...giftForm,
                  is_fullscreen: e.target.value === "1",
                })
              }
            >
              <option value="0">Hayır</option>
              <option value="1">Evet</option>
            </select>
          </label>
          <button type="submit">Hediye ekle</button>
        </div>
      </form>

      <div className="card">
        <h3>Hediyeler</h3>
        <table>
          <thead>
            <tr>
              <th>Kod</th>
              <th>Ad</th>
              <th>Fiyat</th>
              <th>Durum</th>
              <th>İşlem</th>
            </tr>
          </thead>
          <tbody>
            {gifts.map((gift) => (
              <tr key={gift.id}>
                <td>{gift.code}</td>
                <td>
                  {gift.name_tr}
                  {gift.is_fullscreen ? " · fullscreen" : ""}
                </td>
                <td>{gift.coin_price}</td>
                <td>{gift.is_active ? "Aktif" : "Kapalı"}</td>
                <td>
                  <button
                    type="button"
                    className="ghost"
                    onClick={() =>
                      void (async () => {
                        try {
                          const supabase = createClient();
                          const { error: updateError } = await supabase
                            .from("gifts")
                            .update({ is_active: !gift.is_active })
                            .eq("id", gift.id);
                          if (updateError) throw updateError;
                          await load();
                        } catch (err) {
                          setError(friendlyError(err));
                        }
                      })()
                    }
                  >
                    {gift.is_active ? "Pasifleştir" : "Aktifleştir"}
                  </button>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      <form className="card grid" onSubmit={onCreateProduct}>
        <h3>Yeni mağaza ürünü</h3>
        <div className="row">
          <label>
            Kod
            <input
              value={productForm.code}
              onChange={(e) =>
                setProductForm({ ...productForm, code: e.target.value })
              }
              required
            />
          </label>
          <label>
            Tür
            <select
              value={productForm.kind}
              onChange={(e) =>
                setProductForm({ ...productForm, kind: e.target.value })
              }
            >
              {productKinds.map((kind) => (
                <option key={kind} value={kind}>
                  {kind}
                </option>
              ))}
            </select>
          </label>
          <label>
            Türkçe ad
            <input
              value={productForm.name_tr}
              onChange={(e) =>
                setProductForm({ ...productForm, name_tr: e.target.value })
              }
              required
            />
          </label>
          <label>
            İngilizce ad
            <input
              value={productForm.name_en}
              onChange={(e) =>
                setProductForm({ ...productForm, name_en: e.target.value })
              }
            />
          </label>
          <label>
            Jeton
            <input
              type="number"
              min={0}
              value={productForm.coin_price}
              onChange={(e) =>
                setProductForm({ ...productForm, coin_price: e.target.value })
              }
              required
            />
          </label>
          <label>
            Elmas
            <input
              type="number"
              min={0}
              value={productForm.diamond_price}
              onChange={(e) =>
                setProductForm({
                  ...productForm,
                  diamond_price: e.target.value,
                })
              }
              required
            />
          </label>
          {productForm.kind === "lucky_id" ? (
            <label>
              Özel numara
              <input
                value={productForm.lucky_id}
                onChange={(e) =>
                  setProductForm({ ...productForm, lucky_id: e.target.value })
                }
                pattern="[A-Za-z0-9]{3,8}"
                required
              />
            </label>
          ) : null}
          <button type="submit">Ürün ekle</button>
        </div>
      </form>

      <div className="card">
        <h3>Mağaza ürünleri</h3>
        <table>
          <thead>
            <tr>
              <th>Kod</th>
              <th>Tür</th>
              <th>Ad</th>
              <th>Fiyat</th>
              <th>Durum</th>
              <th>İşlem</th>
            </tr>
          </thead>
          <tbody>
            {products.map((product) => (
              <tr key={product.id}>
                <td>{product.code}</td>
                <td>{product.kind}</td>
                <td>{product.name_tr}</td>
                <td>
                  {product.coin_price}j / {product.diamond_price}e
                </td>
                <td>{product.is_active ? "Aktif" : "Kapalı"}</td>
                <td>
                  <button
                    type="button"
                    className="ghost"
                    onClick={() =>
                      void (async () => {
                        try {
                          const supabase = createClient();
                          const { error: updateError } = await supabase
                            .from("products")
                            .update({ is_active: !product.is_active })
                            .eq("id", product.id);
                          if (updateError) throw updateError;
                          await load();
                        } catch (err) {
                          setError(friendlyError(err));
                        }
                      })()
                    }
                  >
                    {product.is_active ? "Pasifleştir" : "Aktifleştir"}
                  </button>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </AdminShell>
  );
}
