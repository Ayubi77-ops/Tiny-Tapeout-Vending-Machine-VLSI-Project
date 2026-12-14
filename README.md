![](../../workflows/gds/badge.svg) ![](../../workflows/docs/badge.svg) ![](../../workflows/test/badge.svg) ![](../../workflows/fpga/badge.svg)

# Tiny Tapeout Vending Machine

Vending machine Verilog untuk Tiny Tapeout, diporting dari prototipe
FPGA Terasic DE2-115 (Cyclone IV).

- [Read the documentation for project](docs/info.md)
- [Catatan penyesuaian FPGA ke ASIC (Bahasa Indonesia)](docs/FPGA_ASIC_NOTES.md)

## Cara kerja singkat

Masukkan koin 5k atau 10k, pilih minuman, tekan beli. Harga 10k untuk
pilihan `00`/`01` dan 15k untuk pilihan `10`/`11`. Saldo maksimal 20k.
Kalau saldo cukup, minuman keluar dan kembalian dihitung. Kalau saldo
kurang, muncul error dan saldo tidak hilang.

Pin lengkap ada di [info.yaml](info.yaml) dan [docs/info.md](docs/info.md):
`ui_in[0]` koin 5k, `ui_in[1]` koin 10k, `ui_in[2]` beli,
`ui_in[4:3]` pilih minuman, `uo_out[3:0]` minuman keluar,
`uo_out[4]` error, `uo_out[5]` saldo maks, `uo_out[7:6]` kembalian,
`uio_out[4:0]` saldo biner.

## What is Tiny Tapeout?

Tiny Tapeout is an educational project that aims to make it easier and cheaper than ever to get your digital and analog designs manufactured on a real chip.

To learn more and get started, visit https://tinytapeout.com.

## Set up your Verilog project

1. Add your Verilog files to the `src` folder.
2. Edit the [info.yaml](info.yaml) and update information about your project, paying special attention to the `source_files` and `top_module` properties. If you are upgrading an existing Tiny Tapeout project, check out our [online info.yaml migration tool](https://tinytapeout.github.io/tt-yaml-upgrade-tool/).
3. Edit [docs/info.md](docs/info.md) and add a description of your project.
4. Adapt the testbench to your design. See [test/README.md](test/README.md) for more information.

The GitHub action will automatically build the ASIC files using [LibreLane](https://www.zerotoasiccourse.com/terminology/librelane/).

## Enable GitHub actions to build the results page

- [Enabling GitHub Pages](https://tinytapeout.com/faq/#my-github-action-is-failing-on-the-pages-part)

## Resources

- [FAQ](https://tinytapeout.com/faq/)
- [Digital design lessons](https://tinytapeout.com/digital_design/)
- [Learn how semiconductors work](https://tinytapeout.com/siliwiz/)
- [Join the community](https://tinytapeout.com/discord)
- [Build your design locally](https://www.tinytapeout.com/guides/local-hardening/)

## What next?

- [Submit your design to the next shuttle](https://app.tinytapeout.com/).
- Edit [this README](README.md) and explain your design, how it works, and how to test it.
- Share your project on your social network of choice:
  - LinkedIn [#tinytapeout](https://www.linkedin.com/search/results/content/?keywords=%23tinytapeout) [@TinyTapeout](https://www.linkedin.com/company/100708654/)
  - Mastodon [#tinytapeout](https://chaos.social/tags/tinytapeout) [@matthewvenn](https://chaos.social/@matthewvenn)
  - X (formerly Twitter) [#tinytapeout](https://twitter.com/hashtag/tinytapeout) [@tinytapeout](https://twitter.com/hashtag/tinytapeout)
  - Bluesky [@tinytapeout.com](https://bsky.app/profile/tinytapeout.com)
