import { useState } from 'react';
import { apiRequest } from '../api/client';
import { copy, formatIdr, type AdminLang } from '../i18n';
import type { AdminCategory, AdminProduct } from '../types';

export function ProductsSection({
  token,
  products,
  categories,
  lang,
  onReload,
}: {
  token: string;
  products: AdminProduct[];
  categories: AdminCategory[];
  lang: AdminLang;
  onReload: () => Promise<void>;
}) {
  const t = copy[lang];
  const [search, setSearch] = useState('');
  const [showNewProduct, setShowNewProduct] = useState(false);
  const [nameId, setNameId] = useState('');
  const [categoryId, setCategoryId] = useState(categories[0]?.id ?? 'perfume');
  const [price, setPrice] = useState('175000');
  const [stock, setStock] = useState('20');
  const [sku, setSku] = useState('');
  const [statusMsg, setStatusMsg] = useState('');

  const filtered = products.filter((p) =>
    `${p.nameId} ${p.nameEn}`.toLowerCase().includes(search.toLowerCase()),
  );

  async function updateVariantStock(variantId: string, nextStock: number) {
    await apiRequest(
      `/api/v1/admin/variants/${variantId}/stock`,
      {
        method: 'PATCH',
        body: JSON.stringify({ stock: Math.max(0, nextStock) }),
      },
      token,
    );
    await onReload();
  }

  async function handleCreateProduct(e: React.FormEvent) {
    e.preventDefault();
    setStatusMsg('');
    const numPrice = Number(price) || 100000;
    const numStock = Number(stock) || 10;
    await apiRequest(
      '/api/v1/admin/products',
      {
        method: 'POST',
        body: JSON.stringify({
          categoryId,
          nameId,
          nameEn: nameId,
          subtitleId: 'Koleksi Riana Wangi',
          subtitleEn: 'Riana Wangi Collection',
          descriptionId: 'Produk aromaterapi & wewangian botanikal Riana Wangi.',
          descriptionEn: 'Riana Wangi botanical fragrance product.',
          price: numPrice,
          rewardPoints: Math.round(numPrice / 10000),
          images: ['assets/images/perfume_emerald.png'],
          variants: [
            {
              sku: sku || `RW-${Date.now()}`,
              label: 'Standard',
              price: numPrice,
              stock: numStock,
            },
          ],
        }),
      },
      token,
    );
    setNameId('');
    setSku('');
    setShowNewProduct(false);
    setStatusMsg(lang === 'id' ? 'Produk berhasil ditambahkan.' : 'Product added.');
    await onReload();
  }

  return (
    <div style={{ display: 'grid', gap: 16 }}>
      <div className="card" style={{ display: 'flex', flexWrap: 'wrap', gap: 12, justifyContent: 'space-between', alignItems: 'center' }}>
        <input
          className="input"
          style={{ maxWidth: 320 }}
          placeholder={lang === 'id' ? 'Cari produk...' : 'Search products...'}
          value={search}
          onChange={(e) => setSearch(e.target.value)}
        />
        <button
          className="btn btn-primary"
          onClick={() => setShowNewProduct((v) => !v)}
        >
          {t.createProduct}
        </button>
      </div>

      {statusMsg && (
        <div className="badge" style={{ padding: '10px 14px' }}>
          {statusMsg}
        </div>
      )}

      {showNewProduct && (
        <form className="card" onSubmit={handleCreateProduct} style={{ display: 'grid', gap: 12 }}>
          <h3 style={{ margin: 0 }}>{t.createProduct}</h3>
          <div className="grid-2">
            <input
              className="input"
              required
              placeholder={lang === 'id' ? 'Nama Produk' : 'Product Name'}
              value={nameId}
              onChange={(e) => setNameId(e.target.value)}
            />
            <select
              className="select"
              value={categoryId}
              onChange={(e) => setCategoryId(e.target.value)}
            >
              {categories.map((c) => (
                <option key={c.id} value={c.id}>
                  {lang === 'id' ? c.nameId : c.nameEn}
                </option>
              ))}
            </select>
            <input
              className="input"
              type="number"
              required
              placeholder="Harga (IDR)"
              value={price}
              onChange={(e) => setPrice(e.target.value)}
            />
            <input
              className="input"
              type="number"
              required
              placeholder="Stok Awal"
              value={stock}
              onChange={(e) => setStock(e.target.value)}
            />
            <input
              className="input"
              placeholder="SKU (opsional)"
              value={sku}
              onChange={(e) => setSku(e.target.value)}
            />
          </div>
          <div style={{ display: 'flex', gap: 8 }}>
            <button type="submit" className="btn btn-primary">
              {t.save}
            </button>
            <button
              type="button"
              className="btn"
              onClick={() => setShowNewProduct(false)}
            >
              {t.cancel}
            </button>
          </div>
        </form>
      )}

      <div className="card table-wrap">
        <table>
          <thead>
            <tr>
              <th>Produk</th>
              <th>Kategori</th>
              <th>Harga</th>
              <th>Varian & Stok</th>
            </tr>
          </thead>
          <tbody>
            {filtered.map((p) => (
              <tr key={p.id}>
                <td>
                  <strong>{lang === 'id' ? p.nameId : p.nameEn}</strong>
                  <div style={{ display: 'flex', gap: 6, marginTop: 4 }}>
                    {p.isBestSeller && <span className="badge">Best Seller</span>}
                    {p.isNewArrival && <span className="badge">New</span>}
                  </div>
                </td>
                <td>{p.categoryId}</td>
                <td>{formatIdr(p.price)}</td>
                <td>
                  <div style={{ display: 'grid', gap: 6 }}>
                    {p.variants.map((v) => (
                      <div
                        key={v.id}
                        style={{ display: 'flex', alignItems: 'center', gap: 8 }}
                      >
                        <span style={{ minWidth: 130 }}>{v.label}</span>
                        <span className="badge">Stok: {v.stock}</span>
                        <button
                          className="btn"
                          style={{ padding: '4px 10px' }}
                          onClick={() => updateVariantStock(v.id, v.stock + 5)}
                        >
                          +5
                        </button>
                        <button
                          className="btn"
                          style={{ padding: '4px 10px' }}
                          onClick={() => updateVariantStock(v.id, v.stock - 1)}
                        >
                          -1
                        </button>
                      </div>
                    ))}
                  </div>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
}
