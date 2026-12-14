# Catatan Penyesuaian: FPGA ke ASIC (Tiny Tapeout)

Proyek: Vending Machine — prototipe FPGA Terasic DE2-115 (Cyclone IV E
EP4CE115F29C7) ke Tiny Tapeout (template tt06, Sky130, `yaml_version: 6`).

Intinya: **logika vending machine tidak perlu dirombak. Yang berubah
adalah bungkusnya** — pin, clock, tampilan, parameter waktu, dan cara
verifikasi. Sukses di FPGA membuktikan FSM-nya benar, tetapi tidak
membuktikan desainnya siap difabrikasi.

## 1. Ringkasan: apa yang dipertahankan, dibuang, dan diganti

| File FPGA | Status di Tiny Tapeout | Alasan |
| --- | --- | --- |
| `vending_fsm.v` | Dipertahankan apa adanya di `src/` | FSM 7 state, sinkron, sudah benar |
| `btn_cond.v` | Dipertahankan, parameter diubah | Logika debounce/sinkronisasi tetap dipakai |
| `vm_timer.v` | **Diganti dengan versi baru di `src/vm_timer.v`** | File aslinya tidak ikut ter-upload, jadi tidak ada di repo ini |
| `vending_top.v` | Diganti `src/project.v` (`tt_um_ayubi77ops_vending_machine`) | Top FPGA memakai pin board, top TT memakai port baku |
| `lcd_ctrl.v` | Dibuang | Tidak ada LCD HD44780 di Tiny Tapeout |
| `seg7.v` | Dibuang | Butuh 28 pin output, TT hanya punya 8 + 8 |
| `vending_pins.qsf` | Dibuang | File pin Quartus, tidak berlaku di ASIC |
| `tb_vending.v` | Diganti `test/test.py` (cocotb) + `test/tb.v` template | Test FPGA memakai hierarki internal dan pin board |

## 2. Perbedaan paling mendasar: FPGA vs ASIC

### 2.1 Target dan sumber daya

- FPGA: logika dipetakan ke LUT, flip-flop, dan blok yang sudah ada di
  chip Cyclone IV. Kalau desain agak boros, biasanya tetap muat.
- ASIC: setiap gerbang benar-benar dibuat di silikon. Area dihitung dari
  jumlah sel dan luas sel, lalu ditambah routing, filler, dan clock tree.
  Desain harus muat dalam tile yang dipilih, di sini `1x1` dulu
  (sekitar 167x108 µm di template ini). Kalau tidak muat, naik ke `1x2`
  atau optimasi RTL, bukan sekadar ganti board.

### 2.2 Pin: dari puluhan pin board ke 24 pin

FPGA DE2-115 punya puluhan pin bebas: 4 `KEY`, 2 `SW`, 2 `LEDR`,
4 `LEDG`, 4 digit 7-segment (28 pin), dan LCD 8-bit + kontrol.

Tiny Tapeout hanya punya 24 pin pengguna: `ui_in[7:0]` input,
`uo_out[7:0]` output, dan `uio_in`/`uio_out`/`uio_oe[7:0]`
bidirectional. Karena itu pemetaan pin harus diputuskan dulu, baru
RTL ditulis. Pemetaan yang dipakai di repo ini:

| TT pin | Fungsi |
| --- | --- |
| `ui_in[0]` | Koin 5k |
| `ui_in[1]` | Koin 10k |
| `ui_in[2]` | Beli |
| `ui_in[4:3]` | Pilih minuman (`00`/`01` = 10k, `10`/`11` = 15k) |
| `ui_in[7:5]` | Tidak dipakai |
| `uo_out[3:0]` | Minuman keluar, one-hot |
| `uo_out[4]` | Error saldo kurang |
| `uo_out[5]` | Saldo maks 20k |
| `uo_out[7:6]` | Kembalian: `00`=0, `01`=5, `10`=10 |
| `uio_out[4:0]` | Saldo biner 0–20 |
| `uio_oe` | `8'b00011111`, hanya `uio[4:0]` yang output |

### 2.3 Tampilan: LCD dan 7-segment harus hilang

- `lcd_ctrl.v` punya counter 22-bit, refresh terus-menerus, dan delay
  power-up 1.500.000 cycle. Di ASIC modul ini hanya membuang area,
  karena tidak ada LCD yang bisa dikendalikan.
- `seg7.v` terlihat kecil, tetapi 4 digit berarti 28 output. Tidak
  mungkin dipetakan ke 8 output TT.
- Penggantinya: saldo dikirim sebagai bilangan biner 5-bit di
  `uio_out[4:0]`, kembalian sebagai kode 2-bit di `uo_out[7:6]`.
  Penguji (cocotb, mikrokontroler, atau demo board) yang mengubah kode
  itu menjadi angka di layar.

### 2.4 Clock dan reset

- FPGA: `CLOCK_50` 50 MHz dari board, reset dari `KEY[0]` aktif-low
  dengan sinkronisasi pelepasannya di `vending_top.v`.
- Tiny Tapeout: clock masuk lewat port baku `clk`, reset lewat
  `rst_n` aktif-low, dan ada `ena` yang bernilai 1 saat desain dipilih
  dan diberi daya. Di wrapper repo ini output di-nol-kan saat
  `ena = 0`.
- `src/config.json` template memakai `CLOCK_PERIOD` 20 ns, alias
  50 MHz. `clock_hz` di `info.yaml` diisi 50.000.000 agar konsisten
  dengan itu. Jangan mencampur angka ini dengan clock test cocotb
  (lihat 2.5).

### 2.5 Parameter waktu: angka yang sama, arti yang beda

Parameter waktu di FPGA dihitung untuk 50 MHz:

| Parameter | FPGA (50 MHz) | Tiny Tapeout di repo ini |
| --- | --- | --- |
| `DEB_CYC` | 1.000.000 = 20 ms | 20 cycle |
| `T_DISP` | 150.000.000 = 3 detik | 10.000 cycle |
| `T_ERR` | 75.000.000 = 1,5 detik | 5.000 cycle |

Kenapa diubah? Clock test cocotb di `test/test.py` adalah 100 kHz
(periode 10 µs). Dengan nilai FPGA, satu kali dispense butuh
150 juta cycle simulasi — test tidak akan selesai dalam waktu wajar.
Dengan nilai baru, dispense = 100 ms simulasi dan error = 50 ms
simulasi, dan tombol cukup ditahan 40 cycle di test.

Konsekuensinya harus dicatat jujur: di clock hardware 50 MHz,
`T_DISP = 10.000` hanya 200 µs, jadi LED dispense hanya menyala
sangat singkat. Kalau mau LED terlihat di demo board, naikkan
`T_DISP`/`T_ERR` (misalnya 1.000.000 / 500.000 = 20 ms / 10 ms di
50 MHz), tetapi test cocotb akan jauh lebih lama. Jangan pakai nilai
FPGA mentah-mentah tanpa menghitung ulang seperti ini.

### 2.6 Tombol: aktif-low di FPGA, aktif-high di Tiny Tapeout

- FPGA: `KEY` aktif-low (0 = ditekan). `btn_cond` menerima `btn_n`.
- Tiny Tapeout: `ui_in` dari testbench/demo board umumnya aktif-high.
  Wrapper di `src/project.v` membalik sinyal (`~ui_in[0]` dan
  seterusnya) sebelum masuk ke `btn_cond`, supaya modul yang sama
  tetap bisa dipakai.
- Debounce panjang (20 ms) masuk akal untuk tombol mekanik di FPGA,
  tetapi di test cocotb tombol adalah sinyal digital bersih. Karena
  itu `DEB_CYC` dikecilkan di versi TT, dan test menahan tombol
  40 cycle agar debounce tetap terlewati.

### 2.7 `vm_timer.v` yang hilang

`vending_top.v` memanggil `vm_timer`, tetapi file itu tidak ada di
file yang di-upload. Di project Quartus kemungkinan besar file itu
ada, hanya ketinggalan saat upload — jadi ini bukan bukti ada bug di
FPGA.

Di repo ini `src/vm_timer.v` adalah **pengganti yang ditulis ulang**,
bukan file asli. Perilaku yang diasumsikan, dari cara FSM memakainya:

- counter reset saat `en = 0` atau `rst_n = 0`,
- `done_err` pulsa 1 clock saat counter mencapai `T_ERR`,
- `done_disp` pulsa 1 clock saat counter mencapai `T_DISP`.

FSM hanya memakai `err_done` di state error dan `timer_done` di state
dispense, jadi kedua done boleh berasal dari counter yang sama.
**Kalau file `vm_timer.v` asli ditemukan, bandingkan dulu.** Kalau
timer asli menahan `done = 1` (bukan pulsa) atau menghitung dengan
cara lain, ganti file pengganti ini dengan file asli dan sesuaikan
parameternya.

### 2.8 Hal yang dilarang / tidak ada di ASIC

- Primitif vendor FPGA (misalnya blok RAM/PLL Altera) tidak boleh
  dipakai. Desain ini untungnya tidak memakainya.
- File `.qsf`, SignalTap, dan pengaturan board Quartus tidak ada
  artinya di flow ASIC.
- `initial` block, delay `#`, `$display`, dan `$finish` hanya boleh
  ada di testbench, tidak di RTL yang disintesis.
- Latch yang tidak disengaja, combinational loop, dan sinyal tanpa
  driver akan ditolak atau menghasilkan area/timing yang buruk di
  Yosys/LibreLane, walaupun di FPGA kadang masih "jalan".

## 3. Verifikasi: caranya ikut berubah

| Aspek | FPGA | Tiny Tapeout |
| --- | --- | --- |
| Test utama | `tb_vending.v` + tekan tombol di board | `test/test.py` cocotb + `test/tb.v` template |
| Clock test | 50 MHz | 100 kHz (10 µs) |
| Cek state | Hierarki internal `dut.u_fsm.state` | Hanya pin luar `uo_out`/`uio_out`, seperti chip asli |
| Skenario | 5 kasus di `tb_vending.v` | 5 kasus yang sama, ditulis ulang di cocotb |
| Sintesis | Quartus | Yosys + LibreLane lewat GitHub Actions |
| Hasil akhir | Bitstream FPGA | GDS, laporan area/sel/utilisasi, DRC/LVS |

Skenario yang dipertahankan: bayar pas, bayar lebih dan kembalian 5,
error saldo kurang dan saldo kembali, clamp 20 dan kembalian 10,
serta error dari 10k. Yang berubah hanya cara menggerakkannya:
tombol ditahan 40 cycle, menunggu dispense 10.100 cycle, dan menunggu
error 5.100 cycle.

## 4. Checklist sebelum submit ke Tiny Tapeout

- [ ] `info.yaml` terisi: judul, author, deskripsi, `clock_hz`,
      `tiles`, `top_module`, `source_files`, dan `pinout`.
- [ ] `source_files` di `info.yaml` sama dengan `PROJECT_SOURCES`
      di `test/Makefile`: `project.v`, `vending_fsm.v`, `btn_cond.v`,
      `vm_timer.v`.
- [ ] `docs/info.md` tidak lagi berisi teks placeholder template.
- [ ] Test cocotb lulus (lokal atau GitHub Actions).
- [ ] GitHub Actions `docs` dan `gds` hijau.
- [ ] Baca laporan GDS: area, jumlah sel, utilisasi, DRC, dan LVS.
      Kalau tidak muat di `1x1`, optimasi RTL dulu sebelum naik tile.
- [ ] GitHub Pages diaktifkan dengan sumber GitHub Actions, supaya
      hasil build bisa dipublikasikan.
- [ ] Repo tetap publik, dan submit lewat app.tinytapeout.com
      sebelum deadline shuttle yang dipilih.

## 5. Yang belum terverifikasi saat catatan ini ditulis

- Perintah Yosys/Icarus/Verilator/cocotb belum dijalankan di mesin
  ini karena tool tersebut tidak terpasang; validasi resmi menunggu
  GitHub Actions di repo (workflow `test`, `docs`, dan `gds`).
- `vm_timer.v` di repo ini adalah pengganti, bukan file asli FPGA
  (lihat 2.7).
- Ukuran tile, tanggal shuttle, dan versi LibreLane/PDK mengikuti
  template yang dipakai saat ini. Kalau shuttle berganti, cek lagi
  template dan dokumentasi Tiny Tapeout terbaru sebelum submit.
