# Articles screen — 2026-10-04

Implemented Figma `NhcKSLxZ2vbzwtVBw9eEj6`, frame `170:7` (Artikel Kulosehat).

- Fixed gradient header, back/settings buttons, horizontally scrolling categories, search and sort.
- Responsive 393px design grid; vertically scrolling feed with one large article, up to four compact horizontal cards, and up to two editorial text cards per group. No duplicated or hardcoded Figma news. Layout sections adapt to the available SQL rows.
- Actual API image URLs, dates, authors, categories, titles and body remain authoritative. Missing/broken images get an explicit placeholder rather than unrelated stock imagery.
- Category and search combine; sorting supports newest, oldest and A–Z. Default dates retain API order as a tie breaker.
- Save icon stores article identifiers locally per saved user account (or guest). Settings can filter saved articles. No new server bookmark endpoint or cross-device sync is claimed.
- Three-dot menu opens article or toggles saved state. Lihat semua switches to full-width article cards.
- Pull-to-refresh and retry are functional; failed refresh retains previously loaded data. Requests time out after 12 seconds.
- Shared bottom navigation is retained. Removed old bottom clipping and duplicate host AppBars only for entry points to this screen.

Static SVG assets from Figma are bundled as `assets/figma/articles_*.svg`: back 25×25; settings background 25×25 and glyph 15×15; search 13.7468×14; sort background 20×20 and rotated glyph 16×16; bookmark and overflow 16×16; arrow 10×10; carousel caption overlay 132×51; divider 349.001×1. All eleven exports contain visible shapes. Article photos are data-supplied, not static Figma assets.

Verification: five screen tests plus four article integration tests; targeted analysis; debug APK build. Golden uses missing-image fixtures to check real empty-image behavior and layout. Existing article-detail design and its remote demo author avatar remain out of scope; the navigation test accounts specifically for the pre-existing avatar's blocked HTTP in widget tests.
