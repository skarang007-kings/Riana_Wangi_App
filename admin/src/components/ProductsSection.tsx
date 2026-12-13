import { useEffect, useState } from 'react';
import { apiRequest } from '../api/client';
import { copy, formatIdr, type AdminLang } from '../i18n';
import type { AdminCategory, AdminProduct } from '../types';

const PRESET_IMAGES = [
  { label: 'Parfum Emerald (perfume_emerald.png)', value: 'assets/images/perfume_emerald.png' },
  { label: 'Reed Diffuser (reed_diffuser.png)', value: 'assets/images/reed_diffuser.png' },
  { label: 'Body Mist (body_mist.png)', value: 'assets/images/body_mist.png' },
  { label: 'Lilin Aromaterapi (scented_candle.png)', value: 'assets/images/scented_candle.png' },
  { label: 'Essential Oil (essential_oil.jpg)', value: 'assets/images/essential_oil.jpg' },
  { label: 'Hand & Body Cream (hand_cream.jpg)', value: 'assets/images/hand_cream.jpg' },
  { label: 'Paket Hadiah (gift_set.jpg)', value: 'assets/images/gift_set.jpg' },
];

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
  const isId = lang === 'id';

  const [search, setSearch] = useState('');
  const [showNewProduct, setShowNewProduct] = useState(false);
  const [showNewCategory, setShowNewCategory] = useState(false);
  const [statusMsg, setStatusMsg] = useState('');
  const [errorMsg, setErrorMsg] = useState('');

  // Add Product form state
  const [nameId, setNameId] = useState('');
  const [nameEn, setNameEn] = useState('');
  const [subtitleId, setSubtitleId] = useState('Eau de Parfum • Tahan 8–10 jam');
  const [descriptionId, setDescriptionId] = useState('');
  const [categoryId, setCategoryId] = useState(categories[0]?.id ?? 'perfume');
  const [price, setPrice] = useState('175000');
  const [originalPrice, setOriginalPrice] = useState('');
  const [variantLabel, setVariantLabel] = useState('50 ml');
  const [stock, setStock] = useState('20');
  const [sku, setSku] = useState('');
  const [imageUrl, setImageUrl] = useState('assets/images/perfume_emerald.png');
  const [isBestSeller, setIsBestSeller] = useState(false);
  const [isNewArrival, setIsNewArrival] = useState(true);
  const [isPopular, setIsPopular] = useState(false);
  const [isRecommended, setIsRecommended] = useState(true);

  // Add Category form state
  const [catId, setCatId] = useState('');
  const [catIdEdited, setCatIdEdited] = useState(false);
  const [catNameId, setCatNameId] = useState('');
  const [catNameEn, setCatNameEn] = useState('');
  const [catGroupId, setCatGroupId] = useState('Wewangian');
  const [catGroupEn, setCatGroupEn] = useState('Fragrance');
  const [catSortOrder, setCatSortOrder] = useState(String(categories.length + 1));
  const [catImageUrl, setCatImageUrl] = useState('assets/images/perfume_emerald.png');

  useEffect(() => {
    if (categories.length > 0 && !categories.some((c) => c.id === categoryId)) {
      setCategoryId(categories[0].id);
    }
    setCatSortOrder(String(categories.length + 1));
  }, [categories, categoryId]);

  const filtered = products.filter((p) =>
    `${p.nameId} ${p.nameEn} ${p.categoryId}`.toLowerCase().includes(search.toLowerCase()),
  );

  async function updateVariantStock(variantId: string, nextStock: number) {
    setErrorMsg('');
    try {
      await apiRequest(
        `/api/v1/admin/variants/${variantId}/stock`,
        {
          method: 'PATCH',
          body: JSON.stringify({ stock: Math.max(0, nextStock) }),
        },
        token,
      );
      await onReload();
    } catch (err) {
      setErrorMsg(err instanceof Error ? err.message : 'Gagal memperbarui stok.');
    }
  }

  async function handleCreateProduct(e: React.FormEvent) {
    e.preventDefault();
    setStatusMsg('');
    setErrorMsg('');
    try {
      const numPrice = Math.max(0, Number(price) || 100000);
      const numOrig = originalPrice.trim() ? Number(originalPrice) : null;
      const numStock = Math.max(0, Number(stock) || 0);
      const trimmedNameId = nameId.trim();
      const trimmedNameEn = nameEn.trim() || trimmedNameId;
      const trimmedSub = subtitleId.trim() || 'Koleksi Riana Wangi';
      const trimmedDesc =
        descriptionId.trim() || 'Produk aromaterapi & wewangian botanikal Riana Wangi.';

      await apiRequest(
        '/api/v1/admin/products',
        {
          method: 'POST',
          body: JSON.stringify({
            categoryId,
            nameId: trimmedNameId,
            nameEn: trimmedNameEn,
            subtitleId: trimmedSub,
            subtitleEn: trimmedSub,
            descriptionId: trimmedDesc,
            descriptionEn: trimmedDesc,
            price: numPrice,
            originalPrice: numOrig && numOrig > numPrice ? numOrig : null,
            isBestSeller,
            isNewArrival,
            isPopular,
            isRecommended,
            rewardPoints: Math.round(numPrice / 10000),
            images: [imageUrl.trim() || 'assets/images/perfume_emerald.png'],
            variants: [
              {
                sku: sku.trim() || `RW-${Date.now()}`,
                label: variantLabel.trim() || 'Standard',
                price: numPrice,
                originalPrice: numOrig && numOrig > numPrice ? numOrig : null,
                stock: numStock,
              },
            ],
          }),
        },
        token,
      );
      setNameId('');
      setNameEn('');
      setDescriptionId('');
      setOriginalPrice('');
      setSku('');
      setShowNewProduct(false);
      setStatusMsg(isId ? 'Produk baru berhasil ditambahkan.' : 'Product added successfully.');
      await onReload();
    } catch (err) {
      setErrorMsg(err instanceof Error ? err.message : 'Gagal menambah produk.');
    }
  }

  async function handleCreateCategory(e: React.FormEvent) {
    e.preventDefault();
    setStatusMsg('');
    setErrorMsg('');
    try {
      const slug = catId
        .trim()
        .toLowerCase()
        .replace(/[^a-z0-9_-]+/g, '_')
        .replace(/^_+|_+$/g, '');

      await apiRequest(
        '/api/v1/admin/categories',
        {
          method: 'POST',
          body: JSON.stringify({
            id: slug,
            nameId: catNameId.trim(),
            nameEn: (catNameEn.trim() || catNameId).trim(),
            groupId: catGroupId.trim() || 'Wewangian',
            groupEn: (catGroupEn.trim() || catGroupId).trim() || 'Fragrance',
            imageUrl: catImageUrl.trim() || 'assets/images/perfume_emerald.png',
            sortOrder: Number(catSortOrder) || categories.length + 1,
          }),
        },
        token,
      );

      setCatId('');
      setCatIdEdited(false);
      setCatNameId('');
      setCatNameEn('');
      setShowNewCategory(false);
      setCategoryId(slug);
      setStatusMsg(
        isId
          ? `Kategori "${catNameId.trim()}" berhasil ditambahkan dan siap dipilih.`
          : `Category "${catNameId.trim()}" added.`,
      );
      await onReload();
    } catch (err) {
      setErrorMsg(err instanceof Error ? err.message : 'Gagal menambah kategori.');
    }
  }

  function handleCatNameIdChange(val: string) {
    setCatNameId(val);
    if (!catIdEdited) {
      const generated = val
        .toLowerCase()
        .trim()
        .replace(/[^a-z0-9]+/g, '_')
        .replace(/^_+|_+$/g, '');
      setCatId(generated);
    }
  }

  return (
    <div style={{ display: 'grid', gap: 16 }}>
      <div
        className="card"
        style={{
          display: 'flex',
          flexWrap: 'wrap',
          gap: 12,
          justifyContent: 'space-between',
          alignItems: 'center',
        }}
      >
        <input
          className="input"
          style={{ maxWidth: 320 }}
          placeholder={isId ? 'Cari nama produk atau kategori...' : 'Search product name or category...'}
          value={search}
          onChange={(e) => setSearch(e.target.value)}
        />
        <div style={{ display: 'flex', flexWrap: 'wrap', gap: 8 }}>
          <button
            type="button"
            className="btn"
            onClick={() => {
              setShowNewCategory((v) => !v);
              setShowNewProduct(false);
            }}
          >
            + {t.createCategory}
          </button>
          <button
            type="button"
            className="btn btn-primary"
            onClick={() => {
              setShowNewProduct((v) => !v);
              setShowNewCategory(false);
            }}
          >
            + {t.createProduct}
          </button>
        </div>
      </div>

      {/* Ringkasan Kategori Aktif */}
      <div className="card" style={{ padding: '14px 18px' }}>
        <div
          style={{
            display: 'flex',
            justifyContent: 'space-between',
            alignItems: 'center',
            marginBottom: 10,
            flexWrap: 'wrap',
            gap: 8,
          }}
        >
          <strong style={{ fontSize: 13.5 }}>
            {isId ? `Kategori Barang Aktif (${categories.length})` : `Active Categories (${categories.length})`}
          </strong>
          <small className="field-hint">
            {isId
              ? 'Kategori baru yang ditambahkan otomatis muncul di aplikasi pelanggan dan pilihan form produk.'
              : 'Newly added categories automatically appear in the customer app and product form.'}
          </small>
        </div>
        <div style={{ display: 'flex', flexWrap: 'wrap', gap: 8 }}>
          {categories.map((c) => (
            <span key={c.id} className="badge" style={{ padding: '5px 12px', gap: 6 }}>
              <span>{isId ? c.nameId : c.nameEn}</span>
              <span style={{ opacity: 0.7 }}>({c.productCount})</span>
            </span>
          ))}
        </div>
      </div>

      {statusMsg && (
        <div className="badge" style={{ padding: '10px 14px' }}>
          {statusMsg}
        </div>
      )}
      {errorMsg && (
        <div className="badge badge-danger" style={{ padding: '10px 14px' }}>
          {errorMsg}
        </div>
      )}

      {/* Form Tambah Kategori */}
      {showNewCategory && (
        <form className="card" onSubmit={handleCreateCategory} style={{ display: 'grid', gap: 14 }}>
          <div>
            <h3 style={{ margin: '0 0 4px' }}>{t.createCategory}</h3>
            <small className="field-hint">
              {isId
                ? 'Lengkapi informasi kategori baru untuk mengelompokkan produk di katalog.'
                : 'Complete the fields below to create a new product category.'}
            </small>
          </div>

          <div className="grid-2">
            <div className="field-group">
              <label className="field-label">
                {isId ? 'Nama Kategori (Indonesia) *' : 'Category Name (Indonesian) *'}
              </label>
              <input
                className="input"
                required
                placeholder="Contoh: Body Lotion"
                value={catNameId}
                onChange={(e) => handleCatNameIdChange(e.target.value)}
              />
              <small className="field-hint">
                {isId
                  ? 'Nama kategori yang ditampilkan saat aplikasi memakai Bahasa Indonesia.'
                  : 'Displayed in the app when Indonesian language is active.'}
              </small>
            </div>

            <div className="field-group">
              <label className="field-label">
                {isId ? 'Nama Kategori (English)' : 'Category Name (English)'}
              </label>
              <input
                className="input"
                placeholder="Contoh: Body Lotion"
                value={catNameEn}
                onChange={(e) => setCatNameEn(e.target.value)}
              />
              <small className="field-hint">
                {isId
                  ? 'Nama kategori versi Bahasa Inggris (otomatis samakan dengan Indonesia jika dikosongkan).'
                  : 'English label for this category (defaults to Indonesian name if empty).'}
              </small>
            </div>

            <div className="field-group">
              <label className="field-label">
                {isId ? 'ID / Slug Kategori *' : 'Category ID / Slug *'}
              </label>
              <input
                className="input"
                required
                placeholder="Contoh: body_lotion"
                value={catId}
                onChange={(e) => {
                  setCatIdEdited(true);
                  setCatId(e.target.value);
                }}
              />
              <small className="field-hint">
                {isId
                  ? 'Kode unik huruf kecil tanpa spasi (otomatis terisi dari nama kategori).'
                  : 'Unique lowercase identifier without spaces (auto-filled from name).'}
              </small>
            </div>

            <div className="field-group">
              <label className="field-label">
                {isId ? 'Urutan Tampil' : 'Sort Order'}
              </label>
              <input
                className="input"
                type="number"
                min={0}
                value={catSortOrder}
                onChange={(e) => setCatSortOrder(e.target.value)}
              />
              <small className="field-hint">
                {isId
                  ? 'Angka urutan tampil di daftar kategori (angka lebih kecil tampil lebih awal).'
                  : 'Display position in the category strip (lower numbers appear first).'}
              </small>
            </div>

            <div className="field-group">
              <label className="field-label">
                {isId ? 'Grup Kategori (Indonesia) *' : 'Category Group (Indonesian) *'}
              </label>
              <input
                className="input"
                required
                placeholder="Contoh: Perawatan"
                value={catGroupId}
                onChange={(e) => setCatGroupId(e.target.value)}
              />
              <small className="field-hint">
                {isId
                  ? 'Kelompok besar kategori (mis. Wewangian, Ruangan, Perawatan, Aromaterapi).'
                  : 'Parent grouping label (e.g. Fragrance, Home Scent, Body Care).'}
              </small>
            </div>

            <div className="field-group">
              <label className="field-label">
                {isId ? 'Grup Kategori (English) *' : 'Category Group (English) *'}
              </label>
              <input
                className="input"
                required
                placeholder="Contoh: Body Care"
                value={catGroupEn}
                onChange={(e) => setCatGroupEn(e.target.value)}
              />
              <small className="field-hint">
                {isId
                  ? 'Nama kelompok kategori dalam Bahasa Inggris (mis. Fragrance, Body Care).'
                  : 'English parent grouping label.'}
              </small>
            </div>

            <div className="field-group">
              <label className="field-label">
                {isId ? 'Ikon / Gambar Kategori *' : 'Category Image *'}
              </label>
              <select
                className="select"
                value={catImageUrl}
                onChange={(e) => setCatImageUrl(e.target.value)}
              >
                {PRESET_IMAGES.map((img) => (
                  <option key={img.value} value={img.value}>
                    {img.label}
                  </option>
                ))}
              </select>
              <small className="field-hint">
                {isId
                  ? 'Gambar thumbnail kategori yang tampil di halaman Kategori aplikasi mobile.'
                  : 'Thumbnail shown on the mobile Categories screen.'}
              </small>
            </div>
          </div>

          <div style={{ display: 'flex', gap: 8 }}>
            <button type="submit" className="btn btn-primary">
              {t.save}
            </button>
            <button
              type="button"
              className="btn"
              onClick={() => setShowNewCategory(false)}
            >
              {t.cancel}
            </button>
          </div>
        </form>
      )}

      {/* Form Tambah Produk */}
      {showNewProduct && (
        <form className="card" onSubmit={handleCreateProduct} style={{ display: 'grid', gap: 14 }}>
          <div>
            <h3 style={{ margin: '0 0 4px' }}>{t.createProduct}</h3>
            <small className="field-hint">
              {isId
                ? 'Setiap kolom di bawah memiliki keterangan fungsi untuk memastikan data tampil akurat di aplikasi pelanggan.'
                : 'Each field includes guidance so the product displays accurately in the customer app.'}
            </small>
          </div>

          <div className="grid-2">
            <div className="field-group">
              <label className="field-label">
                {isId ? 'Nama Produk (Indonesia) *' : 'Product Name (Indonesian) *'}
              </label>
              <input
                className="input"
                required
                placeholder="Contoh: Riana Wangi Cempaka EDP"
                value={nameId}
                onChange={(e) => setNameId(e.target.value)}
              />
              <small className="field-hint">
                {isId
                  ? 'Judul utama produk yang muncul di beranda, katalog, dan halaman detail.'
                  : 'Primary product title shown in home, catalog, and detail screens.'}
              </small>
            </div>

            <div className="field-group">
              <label className="field-label">
                {isId ? 'Nama Produk (English)' : 'Product Name (English)'}
              </label>
              <input
                className="input"
                placeholder="Contoh: Riana Wangi Cempaka EDP"
                value={nameEn}
                onChange={(e) => setNameEn(e.target.value)}
              />
              <small className="field-hint">
                {isId
                  ? 'Judul versi Bahasa Inggris (jika dikosongkan akan memakai Nama Indonesia).'
                  : 'English title (falls back to Indonesian name when left empty).'}
              </small>
            </div>

            <div className="field-group">
              <label className="field-label">
                {isId ? 'Kategori Barang *' : 'Product Category *'}
              </label>
              <select
                className="select"
                value={categoryId}
                onChange={(e) => setCategoryId(e.target.value)}
              >
                {categories.map((c) => (
                  <option key={c.id} value={c.id}>
                    {isId ? c.nameId : c.nameEn}
                  </option>
                ))}
              </select>
              <small className="field-hint">
                {isId
                  ? 'Pilih kategori produk (gunakan tombol "+ Tambah Kategori" jika kategori belum tersedia).'
                  : 'Select a category (use "+ Add Category" if you need a new one).'}
              </small>
            </div>

            <div className="field-group">
              <label className="field-label">
                {isId ? 'Subjudul / Tagline Singkat *' : 'Subtitle / Short Tagline *'}
              </label>
              <input
                className="input"
                required
                placeholder="Contoh: Eau de Parfum • Tahan 8–10 jam"
                value={subtitleId}
                onChange={(e) => setSubtitleId(e.target.value)}
              />
              <small className="field-hint">
                {isId
                  ? 'Keterangan singkat karakter atau daya tahan produk di bawah judul.'
                  : 'Short product highlight displayed under the title.'}
              </small>
            </div>

            <div className="field-group">
              <label className="field-label">
                {isId ? 'Harga Jual (IDR) *' : 'Selling Price (IDR) *'}
              </label>
              <input
                className="input"
                type="number"
                min={1000}
                required
                placeholder="Contoh: 175000"
                value={price}
                onChange={(e) => setPrice(e.target.value)}
              />
              <small className="field-hint">
                {isId
                  ? 'Harga jual aktif dalam Rupiah (angka saja tanpa titik/koma, mis. 175000). Poin reward otomatis dihitung dari harga ini.'
                  : 'Active selling price in IDR (numbers only, e.g. 175000). Reward points are calculated automatically.'}
              </small>
            </div>

            <div className="field-group">
              <label className="field-label">
                {isId ? 'Harga Asli / Coret (IDR, Opsional)' : 'Original / Strikethrough Price (IDR, Optional)'}
              </label>
              <input
                className="input"
                type="number"
                min={0}
                placeholder="Contoh: 220000 (kosongkan jika tidak diskon)"
                value={originalPrice}
                onChange={(e) => setOriginalPrice(e.target.value)}
              />
              <small className="field-hint">
                {isId
                  ? 'Isi lebih tinggi dari Harga Jual untuk menampilkan harga coret dan persentase diskon.'
                  : 'Enter a value higher than Selling Price to display a discount badge.'}
              </small>
            </div>

            <div className="field-group">
              <label className="field-label">
                {isId ? 'Label Varian Awal *' : 'Initial Variant Label *'}
              </label>
              <input
                className="input"
                required
                placeholder="Contoh: 50 ml / Standard / Ceramic Jar"
                value={variantLabel}
                onChange={(e) => setVariantLabel(e.target.value)}
              />
              <small className="field-hint">
                {isId
                  ? 'Ukuran atau varian yang dipilih konsumen saat menambah ke keranjang (mis. 50 ml).'
                  : 'Size or variant label shown on the product detail selector (e.g. 50 ml).'}
              </small>
            </div>

            <div className="field-group">
              <label className="field-label">
                {isId ? 'Stok Awal *' : 'Initial Stock *'}
              </label>
              <input
                className="input"
                type="number"
                min={0}
                required
                placeholder="Contoh: 20"
                value={stock}
                onChange={(e) => setStock(e.target.value)}
              />
              <small className="field-hint">
                {isId
                  ? 'Jumlah unit stok awal yang tersedia untuk varian ini (bisa diubah cepat nanti dengan +5 / -1).'
                  : 'Initial stock count available for this variant.'}
              </small>
            </div>

            <div className="field-group">
              <label className="field-label">
                {isId ? 'Kode SKU (Opsional)' : 'SKU Code (Optional)'}
              </label>
              <input
                className="input"
                placeholder="Contoh: RW-EDP03-50"
                value={sku}
                onChange={(e) => setSku(e.target.value)}
              />
              <small className="field-hint">
                {isId
                  ? 'Kode inventaris unik varian. Jika dikosongkan, sistem akan membuat SKU otomatis.'
                  : 'Unique inventory code. Leave blank to auto-generate.'}
              </small>
            </div>

            <div className="field-group">
              <label className="field-label">
                {isId ? 'Gambar Produk *' : 'Product Image *'}
              </label>
              <select
                className="select"
                value={imageUrl}
                onChange={(e) => setImageUrl(e.target.value)}
              >
                {PRESET_IMAGES.map((img) => (
                  <option key={img.value} value={img.value}>
                    {img.label}
                  </option>
                ))}
              </select>
              <small className="field-hint">
                {isId
                  ? 'Pilih foto produk yang akan ditampilkan sebagai thumbnail utama di katalog.'
                  : 'Select the primary image displayed in the catalog.'}
              </small>
            </div>
          </div>

          <div className="field-group">
            <label className="field-label">
              {isId ? 'Deskripsi Produk' : 'Product Description'}
            </label>
            <textarea
              className="input"
              rows={3}
              placeholder={
                isId
                  ? 'Contoh: Perpaduan bunga cempaka, teh putih, dan cendana lembut untuk aroma menenangkan sepanjang hari.'
                  : 'Describe fragrance notes, ingredients, and usage.'
              }
              value={descriptionId}
              onChange={(e) => setDescriptionId(e.target.value)}
            />
            <small className="field-hint">
              {isId
                ? 'Penjelasan detail mengenai aroma, bahan, ukuran, dan manfaat produk.'
                : 'Detailed notes about scent profile, ingredients, and benefits.'}
            </small>
          </div>

          <div className="field-group">
            <label className="field-label">
              {isId ? 'Penempatan & Badge Etalase' : 'Storefront Badges & Placement'}
            </label>
            <div className="checkbox-row">
              <label className="checkbox-item">
                <input
                  type="checkbox"
                  checked={isBestSeller}
                  onChange={(e) => setIsBestSeller(e.target.checked)}
                />
                <span>Best Seller</span>
              </label>
              <label className="checkbox-item">
                <input
                  type="checkbox"
                  checked={isNewArrival}
                  onChange={(e) => setIsNewArrival(e.target.checked)}
                />
                <span>{isId ? 'Produk Baru (New Arrival)' : 'New Arrival'}</span>
              </label>
              <label className="checkbox-item">
                <input
                  type="checkbox"
                  checked={isPopular}
                  onChange={(e) => setIsPopular(e.target.checked)}
                />
                <span>{isId ? 'Populer' : 'Popular'}</span>
              </label>
              <label className="checkbox-item">
                <input
                  type="checkbox"
                  checked={isRecommended}
                  onChange={(e) => setIsRecommended(e.target.checked)}
                />
                <span>{isId ? 'Rekomendasi' : 'Recommended'}</span>
              </label>
            </div>
            <small className="field-hint">
              {isId
                ? 'Centang untuk menampilkan produk ini di bagian khusus pada halaman Beranda aplikasi pelanggan.'
                : 'Checked flags determine which home sections showcase this product.'}
            </small>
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
              <th>{isId ? 'Produk' : 'Product'}</th>
              <th>{isId ? 'Kategori' : 'Category'}</th>
              <th>{isId ? 'Harga' : 'Price'}</th>
              <th>{isId ? 'Varian & Stok' : 'Variants & Stock'}</th>
            </tr>
          </thead>
          <tbody>
            {filtered.map((p) => (
              <tr key={p.id}>
                <td>
                  <strong>{isId ? p.nameId : p.nameEn}</strong>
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
