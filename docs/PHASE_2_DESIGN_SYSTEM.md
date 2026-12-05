# RIANA WANGI — Phase 2: UI/UX Design System

## 1. Visual Direction (Based on Reference Layout)
- **Aesthetic**: Modern, clean, minimal mobile commerce. White surfaces (`#FFFFFF`) and light botanical canvas (`#F7F8F7`) paired with signature emerald/forest greens.
- **Focus**: Product photography on neutral studio containers, generous breathing room, crisp 1px borders (`#E8EAE8`), minimal soft shadows, consistent pill CTAs, and outline iconography.
- **Strict Brand Rule**: Zero third-party marketplace branding. All logos, copy, and product lines belong exclusively to **RIANA WANGI**.

## 2. Color Tokens (`AppColors`)
| Token | Hex | Usage |
| :--- | :--- | :--- |
| `primaryGreen` | `#168A35` | Primary buttons, active bottom nav, active chips, badges, prices/links |
| `darkGreen` | `#075B25` | Splash atmospheric backdrop, header accents, membership card & hero banners |
| `accentGreen` | `#A8E84A` | Splash CTA highlight, promo accent badges, reward highlights |
| `background` | `#F7F8F7` | Main scaffold canvas |
| `surface` | `#FFFFFF` | Cards, bottom sheets, search bar, bottom navigation bar |
| `primaryText` | `#171717` | Headings, product names, prices |
| `secondaryText` | `#777777` | Subtitles, metadata, inactive icons, strikethrough prices |
| `border` | `#E8EAE8` | Card outlines, input borders, dividers |
| `discountRed` | `#E53935` | Discount percentage pills (e.g., `-25%`) |
| `ratingAmber` | `#F59E0B` | Product rating stars |

## 3. Typography (`AppTypography`)
- **Font Family**: `Plus Jakarta Sans` (clean geometric humanist sans-serif).
- **Scale**:
  - `displayLarge`: 28sp SemiBold/Bold (Onboarding headline, Splash title)
  - `headlineMedium`: 20sp Bold (Screen titles, Promo headlines)
  - `titleMedium`: 16sp SemiBold (Section headers, Product Detail title)
  - `bodyMedium`: 14sp Regular/Medium (Product card titles, descriptions)
  - `labelMedium`: 12sp Medium/SemiBold (Chips, badges, bottom nav labels)
  - `labelSmall`: 11sp Regular (Stock hints, metadata)

## 4. Shape, Spacing & Elevation
- **Spacing Scale**: `4`, `8`, `12`, `16`, `20`, `24`, `32` dp.
- **Radii**:
  - `radiusSm`: `8dp` (Badges, small tags)
  - `radiusMd`: `12dp` (Product image containers, thumbnails)
  - `radiusLg`: `16dp` (Product cards, summary cards, banners)
  - `radiusPill`: `999dp` (Primary/Secondary buttons, Search bar, Filter chips)
- **Elevation**: Subtle `BoxShadow(color: Color(0x0A000000), blurRadius: 12, offset: Offset(0, 4))` paired with `1px` `#E8EAE8` border.

## 5. Responsive Breakpoints (Phone & Tablet/iPad)
- **Phone (`< 600dp`)**: 2-column product grid, bottom navigation bar (5 tabs: Home, Shop, Orders, Rewards, Account), single-column checkout/detail flow.
- **Tablet Portrait (`600dp – 899dp`)**: 3-column product grid, wider promo & category layouts, two-pane product detail/cart summary when appropriate, NavigationRail or centered floating bottom bar.
- **Tablet Landscape (`>= 900dp`)**: 4-column product grid, persistent `NavigationRail` on the left, side-by-side Product Detail (gallery left, info/actions right) and Shopping Cart (items left, summary card right).
