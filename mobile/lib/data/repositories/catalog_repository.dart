import '../models/category.dart';
import '../models/product.dart';

/// Realistic RIANA WANGI development catalog repository.
/// Structured so Phase 4 REST API integration drops in without UI changes.
class CatalogRepository {
  const CatalogRepository();

  static const List<ProductCategory> categories = [
    ProductCategory(
      id: 'perfume',
      nameId: 'Parfum Signature',
      nameEn: 'Signature Perfume',
      groupId: 'Wewangian',
      groupEn: 'Fragrance',
      imageAsset: 'assets/images/perfume_emerald.png',
      productCount: 3,
    ),
    ProductCategory(
      id: 'home_scent',
      nameId: 'Reed Diffuser',
      nameEn: 'Reed Diffuser',
      groupId: 'Ruangan',
      groupEn: 'Home Scent',
      imageAsset: 'assets/images/reed_diffuser.png',
      productCount: 2,
    ),
    ProductCategory(
      id: 'body_care',
      nameId: 'Body Mist & Care',
      nameEn: 'Body Mist & Care',
      groupId: 'Perawatan',
      groupEn: 'Body Care',
      imageAsset: 'assets/images/body_mist.png',
      productCount: 2,
    ),
    ProductCategory(
      id: 'candles',
      nameId: 'Lilin Aromaterapi',
      nameEn: 'Scented Candles',
      groupId: 'Ruangan',
      groupEn: 'Home Scent',
      imageAsset: 'assets/images/scented_candle.png',
      productCount: 2,
    ),
    ProductCategory(
      id: 'essential_oil',
      nameId: 'Essential Oil',
      nameEn: 'Essential Oils',
      groupId: 'Aromaterapi',
      groupEn: 'Aromatherapy',
      imageAsset: 'assets/images/essential_oil.jpg',
      productCount: 2,
    ),
    ProductCategory(
      id: 'gift_set',
      nameId: 'Paket Hadiah',
      nameEn: 'Gift Sets',
      groupId: 'Eksklusif',
      groupEn: 'Exclusive',
      imageAsset: 'assets/images/gift_set.jpg',
      productCount: 1,
    ),
  ];

  static const List<Product> products = [
    Product(
      id: 'rw-edp-01',
      categoryId: 'perfume',
      nameId: 'Riana Wangi Rimba Melati EDP',
      nameEn: 'Riana Wangi Rimba Melati EDP',
      subtitleId: 'Eau de Parfum • Tahan 8–10 jam',
      subtitleEn: 'Eau de Parfum • 8–10h longevity',
      descriptionId:
          'Perpaduan elegan melati keraton, daun teh hijau segar, dan sentuhan kayu cendana hangat. Diformulasikan untuk iklim tropis agar terasa ringan namun berkarakter sepanjang hari.',
      descriptionEn:
          'An elegant blend of Javanese jasmine, crisp green tea leaves, and warm sandalwood base notes. Crafted for tropical weather to feel airy yet lasting all day.',
      imageAssets: [
        'assets/images/perfume_emerald.png',
        'assets/images/gift_set.jpg',
      ],
      price: 249000,
      originalPrice: 320000,
      rating: 4.9,
      reviewCount: 428,
      stock: 24,
      isBestSeller: true,
      isPopular: true,
      isRecommended: true,
      rewardPoints: 25,
      variants: [
        ProductVariant(
          id: 'edp01-30',
          label: '30 ml',
          price: 179000,
          originalPrice: 220000,
          stock: 15,
        ),
        ProductVariant(
          id: 'edp01-50',
          label: '50 ml',
          price: 249000,
          originalPrice: 320000,
          stock: 24,
        ),
        ProductVariant(
          id: 'edp01-100',
          label: '100 ml',
          price: 389000,
          originalPrice: 460000,
          stock: 8,
        ),
      ],
    ),
    Product(
      id: 'rw-dif-01',
      categoryId: 'home_scent',
      nameId: 'Serambi Teh Hijau Reed Diffuser',
      nameEn: 'Green Tea Sanctuary Reed Diffuser',
      subtitleId: 'Pengharum Ruangan Botanikal • 120 ml',
      subtitleEn: 'Botanical Home Fragrance • 120 ml',
      descriptionId:
          'Menghadirkan suasana ruang tamu yang tenang dengan aroma teh hijau pegunungan, bergamot, dan serai lembut. Dilengkapi 6 batang rotan alami.',
      descriptionEn:
          'Creates a calm sanctuary indoors with highland green tea, bergamot zest, and soft lemongrass. Includes 6 natural rattan reeds.',
      imageAssets: [
        'assets/images/reed_diffuser.png',
        'assets/images/scented_candle.png',
      ],
      price: 165000,
      originalPrice: 215000,
      rating: 4.8,
      reviewCount: 312,
      stock: 19,
      isBestSeller: true,
      isPopular: true,
      rewardPoints: 17,
      variants: [
        ProductVariant(
          id: 'dif01-120',
          label: '120 ml (White Tea)',
          price: 165000,
          originalPrice: 215000,
          stock: 19,
        ),
        ProductVariant(
          id: 'dif01-200',
          label: '200 ml (Signature)',
          price: 245000,
          originalPrice: 295000,
          stock: 11,
        ),
      ],
    ),
    Product(
      id: 'rw-mist-01',
      categoryId: 'body_care',
      nameId: 'Embun Pagi Botanical Body Mist',
      nameEn: 'Morning Dew Botanical Body Mist',
      subtitleId: 'Segar Alami & Bebas Paraben • 100 ml',
      subtitleEn: 'Fresh & Paraben-Free • 100 ml',
      descriptionId:
          'Body mist ringan dengan ekstrak aloe vera dan aroma embun daun pandan, pear segar, serta musk putih yang lembut di kulit.',
      descriptionEn:
          'Lightweight botanical mist enriched with aloe vera, crisp pear, pandan leaf, and soft white musk gentle on skin.',
      imageAssets: [
        'assets/images/body_mist.png',
        'assets/images/hand_cream.jpg',
      ],
      price: 119000,
      originalPrice: 149000,
      rating: 4.7,
      reviewCount: 254,
      stock: 32,
      isNewArrival: true,
      isPopular: true,
      isRecommended: true,
      rewardPoints: 12,
      variants: [
        ProductVariant(
          id: 'mist01-100',
          label: '100 ml (Morning Dew)',
          price: 119000,
          originalPrice: 149000,
          stock: 32,
        ),
        ProductVariant(
          id: 'mist01-rose',
          label: '100 ml (Wild Rose)',
          price: 125000,
          originalPrice: 155000,
          stock: 18,
        ),
      ],
    ),
    Product(
      id: 'rw-cnd-01',
      categoryId: 'candles',
      nameId: 'Senja Kayu Manis Soy Candle',
      nameEn: 'Cinnamon Dusk Soy Candle',
      subtitleId: '100% Lilin Kedelai Alami • 200 g',
      subtitleEn: '100% Natural Soy Wax • 200 g',
      descriptionId:
          'Lilin aromaterapi berbahan dasar soy wax alami dengan sumbu katun bebas timbal. Membakar bersih hingga 45 jam dengan aroma kayu manis, vanila, dan cedarwood.',
      descriptionEn:
          'Hand-poured natural soy wax candle with lead-free cotton wick. Burns cleanly for up to 45 hours with notes of warm cinnamon, vanilla, and cedarwood.',
      imageAssets: [
        'assets/images/scented_candle.png',
        'assets/images/reed_diffuser.png',
      ],
      price: 189000,
      originalPrice: 230000,
      rating: 4.9,
      reviewCount: 189,
      stock: 14,
      isNewArrival: true,
      isBestSeller: true,
      rewardPoints: 19,
      variants: [
        ProductVariant(
          id: 'cnd01-200',
          label: '200 g (Ceramic Jar)',
          price: 189000,
          originalPrice: 230000,
          stock: 14,
        ),
        ProductVariant(
          id: 'cnd01-travel',
          label: '90 g (Travel Tin)',
          price: 99000,
          stock: 20,
        ),
      ],
    ),
    Product(
      id: 'rw-oil-01',
      categoryId: 'essential_oil',
      nameId: 'Pure Eucalyptus & Lavender Oil',
      nameEn: 'Pure Eucalyptus & Lavender Oil',
      subtitleId: '100% Pure Essential Oil • 15 ml',
      subtitleEn: '100% Pure Essential Oil • 15 ml',
      descriptionId:
          'Minyak esensial murni hasil distilasi uap untuk diffuser maupun relaksasi. Membantu meredakan penat dan menjaga kualitas istirahat Anda.',
      descriptionEn:
          'Steam-distilled pure essential oil blend for ultrasonic diffusers and mindful relaxation.',
      imageAssets: [
        'assets/images/essential_oil.jpg',
      ],
      price: 135000,
      rating: 4.8,
      reviewCount: 164,
      stock: 28,
      isPopular: true,
      rewardPoints: 14,
      variants: [
        ProductVariant(
          id: 'oil01-15',
          label: '15 ml (Relax)',
          price: 135000,
          stock: 28,
        ),
        ProductVariant(
          id: 'oil01-30',
          label: '30 ml (Relax)',
          price: 229000,
          originalPrice: 260000,
          stock: 12,
        ),
      ],
    ),
    Product(
      id: 'rw-crm-01',
      categoryId: 'body_care',
      nameId: 'Sari Vetiver Nourishing Hand & Body Cream',
      nameEn: 'Vetiver Botanical Hand & Body Cream',
      subtitleId: 'Shea Butter & Vitamin E • 250 ml',
      subtitleEn: 'Shea Butter & Vitamin E • 250 ml',
      descriptionId:
          'Krim pelembap cepat meresap dengan shea butter, minyak jojoba, dan aroma akar wangi lembut yang menenangkan kulit kering.',
      descriptionEn:
          'Fast-absorbing nourishing cream with shea butter, jojoba oil, and calming Indonesian vetiver scent.',
      imageAssets: [
        'assets/images/hand_cream.jpg',
      ],
      price: 145000,
      originalPrice: 175000,
      rating: 4.7,
      reviewCount: 141,
      stock: 22,
      isNewArrival: true,
      isRecommended: true,
      rewardPoints: 15,
      variants: [
        ProductVariant(
          id: 'crm01-250',
          label: '250 ml (Pump)',
          price: 145000,
          originalPrice: 175000,
          stock: 22,
        ),
        ProductVariant(
          id: 'crm01-75',
          label: '75 ml (Hand Tube)',
          price: 75000,
          stock: 35,
        ),
      ],
    ),
    Product(
      id: 'rw-set-01',
      categoryId: 'gift_set',
      nameId: 'Riana Wangi Signature Hampers Set',
      nameEn: 'Riana Wangi Signature Gift Set',
      subtitleId: 'Parfum 50ml + Mini Candle + Kartu Ucapan',
      subtitleEn: '50ml EDP + Mini Candle + Gift Card',
      descriptionId:
          'Paket hadiah eksklusif Riana Wangi dalam kotak keras bertekstur linen hijau zamrud. Cocok untuk hantaran, ulang tahun, maupun apresiasi spesial.',
      descriptionEn:
          'Curated luxury gift box featuring our 50ml Signature EDP and mini botanical soy candle with complimentary greeting card.',
      imageAssets: [
        'assets/images/gift_set.jpg',
        'assets/images/perfume_emerald.png',
      ],
      price: 349000,
      originalPrice: 480000,
      rating: 5.0,
      reviewCount: 98,
      stock: 9,
      isBestSeller: true,
      isRecommended: true,
      rewardPoints: 35,
      variants: [
        ProductVariant(
          id: 'set01-melati',
          label: 'Set Rimba Melati',
          price: 349000,
          originalPrice: 480000,
          stock: 9,
        ),
        ProductVariant(
          id: 'set01-vetiver',
          label: 'Set Sari Vetiver',
          price: 359000,
          originalPrice: 480000,
          stock: 6,
        ),
      ],
    ),
    Product(
      id: 'rw-edp-02',
      categoryId: 'perfume',
      nameId: 'Cendana Nusa Extrait de Parfum',
      nameEn: 'Nusa Sandalwood Extrait de Parfum',
      subtitleId: 'Extrait Concentration • Tahan 12 jam',
      subtitleEn: 'Extrait Concentration • 12h longevity',
      descriptionId:
          'Komposisi woody-floral intens dari cendana NTT, kapulaga, iris, dan amber lembut untuk acara malam maupun momen istimewa.',
      descriptionEn:
          'Intense woody-floral composition blending Timor sandalwood, cardamom, iris, and smooth amber.',
      imageAssets: [
        'assets/images/perfume_emerald.png',
      ],
      price: 325000,
      originalPrice: 390000,
      rating: 4.9,
      reviewCount: 215,
      stock: 11,
      isBestSeller: true,
      isRecommended: true,
      rewardPoints: 33,
      variants: [
        ProductVariant(
          id: 'edp02-50',
          label: '50 ml',
          price: 325000,
          originalPrice: 390000,
          stock: 11,
        ),
      ],
    ),
  ];
}
