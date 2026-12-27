# Indonesia Container Logistics Simulator

Game simulasi logistik kontainer Android offline berbasis Godot 4.3.

## Identitas dan alur operasional
- Kantor dan garasi: Giovindo Berkat Abadi.
- Pengambilan kontainer: Container Yard Terminal Peti Kemas Semarang (Pelindo).
- Gudang penerima dan lokasi bongkar: PT Cipta Padang Berlian.
- Acuan armada: Isuzu Giga GVR putih dan tractor head Giga/Hino dengan trailer.
- Acuan kontainer: Meratus, Maersk, dan ONE.
- Acuan alat berat: RTG dan reach stacker SANY.

## Fitur yang sudah dimasukkan ke vertical slice
- Lingkungan 3D prosedural: kantor/garasi, jalan, container yard, RTG, kapal, dan gudang.
- Truk tractor head bergaya Giga dengan trailer, roda, kabin, kaca, bumper, dan chassis.
- Kontainer dengan detail corrugation, corner castings, dan branding.
- Trailer dengan artikulasi kemudi yang mengikuti arah belok tractor head.
- Animasi prosedural kontainer naik ke trailer saat muat dan turun saat bongkar.
- Validasi berhenti penuh sebelum interaksi muat/bongkar.
- Mini-map 2D dinamis dengan posisi truk dan penanda tujuan.
- Kamera third-person yang dapat diubah jaraknya.
- Kontrol sentuh hold-to-steer, gas, rem, klakson, kamera, dan tombol aksi.
- HUD misi, kecepatan, transmisi, bahan bakar, uang, dan tujuan.
- Alur misi: terima SPK di garasi -> menuju yard -> muat kontainer -> antar ke gudang -> bongkar -> pembayaran.
- Gameplay dan aset prosedural berjalan offline.

## Batasan yang masih harus diselesaikan sebelum rilis final
Versi ini merupakan vertical slice yang jauh lebih lengkap daripada prototipe awal, tetapi belum boleh dianggap sebagai rilis final terverifikasi. Model 3D masih dibuat secara prosedural, bukan model hasil pemindaian/foto atau aset 3D profesional. Model kendaraan dan alat berat masih prosedural; artikulasi trailer dan animasi kontainer saat muat/bongkar masih simulasi sederhana, bukan simulasi hidrolik/physics penuh. AI reach stacker, audio mesin/klakson, optimasi perangkat, serta pengujian di perangkat Android nyata masih perlu penyempurnaan.

## Build APK
Workflow Android tersedia di `.github/workflows/android-apk.yml`. Setiap perubahan pada project, scene, atau script memicu build APK. Unduh artefak `ContainerLogistics-Android` dari tab Actions setelah workflow berhasil.
