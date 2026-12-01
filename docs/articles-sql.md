# Artikel Helavio dari MySQL

Backend Laravel yang sudah ada di `C:\xampp\htdocs\Kulo sehat` menyediakan
`GET /api/articles` dan membaca tabel MySQL `articles`. Aplikasi Flutter memuat
hingga 100 artikel terbaru dengan status `published`. Beranda menampilkan lima
artikel pertama; tab Artikel menampilkan semuanya. Tarik daftar ke bawah untuk
memuat ulang setelah menambah artikel.

Cara termudah menambah artikel adalah lewat panel admin Laravel di
`http://127.0.0.1:8000/admin/articles/create`. Form tersebut mengisi slug,
penulis, kategori, status, dan unggahan gambar secara otomatis. Akun harus
memiliki peran admin.

Jika memasukkan langsung lewat phpMyAdmin, kolom wajib tabel `articles` adalah
`title`, `slug` unik, `content`, `status`, `user_id`, dan `category_id`.
`user_id` harus ada di tabel `users`, `category_id` harus ada di `categories`.
Gunakan `status = 'published'`; status `draft` memang tidak muncul di API.
`image` dapat kosong atau berisi path relatif seperti `articles/foto.jpg` untuk
berkas yang tersedia di `storage/app/public/articles/foto.jpg`. Jalankan
`php artisan storage:link` di backend sekali jika tautan `/storage/` belum ada.

Contoh SQL setelah memastikan ada pengguna dan kategori bernama Dewasa:

```sql
SELECT id, name FROM users;
SELECT id, name, slug FROM categories;

INSERT INTO articles
  (title, slug, content, image, status, user_id, category_id, created_at, updated_at)
VALUES
  ('Tips Tidur Sehat', 'tips-tidur-sehat-2026',
   'Tuliskan isi artikel di sini.', NULL, 'published',
   1, 1, NOW(), NOW());
```

Ganti kedua ID `1` sesuai hasil SELECT. Jangan memasukkan baris contoh di atas
tanpa memeriksa ID yang benar. Karena API memakai `auth:sanctum`, login mobile
harus berhasil sebelum daftar artikel bisa ditampilkan. Saat debug di HP via
USB, jalankan backend pada port 8000 dan
`C:\androidsdk\platform-tools\adb.exe reverse tcp:8000 tcp:8000`.

Jika muncul pesan gagal memuat artikel, pastikan MySQL XAMPP berjalan, lalu
periksa `http://127.0.0.1:8000/api/articles` menggunakan token login. Respons
yang benar berisi `success: true` dan `data` berupa daftar artikel.
