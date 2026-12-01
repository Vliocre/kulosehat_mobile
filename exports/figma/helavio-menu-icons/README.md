# Ikon menu Helavio

Empat PNG RGBA, masing-masing 1024 x 1024 piksel:

- helavio-panduan.png
- helavio-keluhan.png
- helavio-pesan.png
- helavio-langganan.png

Diekspor langsung dari widget Flutter yang digunakan aplikasi. Latar pastel,
gradasi, dan bayangan tetap dipertahankan; area di luar sudut membulat transparan.
Tidak ada teks label di dalam gambar.

## Memasukkan ke Figma

1. Drag keempat PNG ke canvas Figma (atau gunakan Place image).
2. Atur ukuran setiap gambar menjadi W 40 dan H 40 agar sama dengan aplikasi.
3. Letakkan label Panduan, Keluhan, Pesan, dan Langganan sebagai teks terpisah.

PNG merupakan gambar raster, bukan kumpulan layer vektor yang dapat diedit.

Untuk mengekspor ulang setelah perubahan ikon, jalankan dari folder KuloSehat:

```sh
flutter test tool/export_feature_icons.dart
```
