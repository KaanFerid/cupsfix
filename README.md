# cupsfix

**[Türkçe](#türkçe) · [English](#english)**

---

<a id="türkçe"></a>

## 🇹🇷 Türkçe

Etkilenen Pardus ETAP tahtalarında bozulmuş olan `/etc/cups/cupsd.conf` dosyasını onarır. Bu bozukluk, `2.4.2-3+deb12u11` sürümüne güncelleme sonrasında CUPS'un yapılandırma doğrulamasında hata vermesine neden olur.

### Sorun

Bazı ETAP tahtalarında `/etc/cups/cupsd.conf` dosyası harici müdahale sonucunda değişmiş ve paketle gelen varsayılan dosyadan farklılaşmıştır. Aşağıdaki direktifler, geçerli oldukları `<Policy>` bloklarının **dışında** tanımlanmıştır:

- `JobPrivateAccess`
- `JobPrivateValues`
- `SubscriptionPrivateAccess`
- `SubscriptionPrivateValues`

| CUPS sürümü | Davranış |
|---|---|
| `2.4.2-3+deb12u9` | Bilinmeyen direktifleri uyarı olarak raporlar, ancak yapılandırmayı geçerli kabul edip çalışmaya devam eder. |
| `2.4.2-3+deb12u11` | Aynı direktifleri olması gerektiği gibi yapılandırma hatası sayar. `cupsd.conf` doğrulaması başarısız olur ve servis başlamaz. |

**Sorun `u11` paketinden kaynaklanmamaktadır.** Standart varsayılan yapılandırma dosyası `u9` ve `u11` paketlerinde aynıdır. Güncelleme, daha önce `u9` tarafından tolere edilen mevcut yapılandırma bozukluğunu görünür hâle getirmiştir.

### Betik ne yapar?

1. Mevcut `cupsd.conf` dosyasını doğrular. Dosya geçerliyse **hiçbir şey yapmaz** (güvenle tekrar çalıştırılabilir). `u9` üzerindeki "bilinmeyen direktif" uyarıları da sorun olarak algılanır.
2. Mevcut yapılandırmayı zaman damgalı olarak yedekler: `/etc/cups/cupsd.conf.bak.YYYYMMDD-SSDDSS`. Tekrar çalıştırma önceki yedeğin üzerine yazmaz.
3. `/etc/cups/cupsd.conf` dosyasını paketle gelen varsayılan dosya (`/usr/share/cups/cupsd.conf.default`) ile değiştirir. Dosyanın mevcut sahibi ve izinleri korunur.
4. Yeni dosyayı `cupsd -t` ile doğrular. Doğrulama başarısız olursa **otomatik olarak eski dosyayı geri yükler**.
5. CUPS servisini yeniden başlatır ve çalıştığını kontrol eder.

> ⚠️ **Dikkat:** Bu işlem CUPS'u varsayılan yapılandırmasına döndürür. Tahtada `cupsd.conf` içinde cihaza özel yazıcı veya erişim ayarları varsa, işlemden sonra bunları yeniden uygulamanız gerekir (referans için yedek dosya saklanır).

### Seçenekler

| Seçenek | Açıklama |
|---|---|
| `--check` | Yalnızca tahtanın etkilenip etkilenmediğini raporlar, hiçbir değişiklik yapmaz. |
| `--force` | Yapılandırma geçerli görünse bile varsayılanı geri yükler. |
| `--help` | Kullanım bilgisini gösterir. |

**Çıkış kodları:** `0` başarılı veya etkilenmemiş · `1` hata · `2` etkilenmiş (yalnızca `--check` ile)

### Çalıştırma yöntemleri

Durumunuza uygun olanı seçin. Tüm yöntemler `sudo` / root yetkisi gerektirir.

#### Yöntem 1: Tek satır (en hızlısı)

Betiği tek adımda indirir ve çalıştırır:

```bash
curl -fsSL https://raw.githubusercontent.com/KaanFerid/cupsfix/main/fix-cups.sh | sudo bash
```

Seçenek vermek için `bash -s --` kullanın:

```bash
curl -fsSL https://raw.githubusercontent.com/KaanFerid/cupsfix/main/fix-cups.sh | sudo bash -s -- --check
```

Ağına güvendiğiniz tek bir tahtada hızlı çözüm için idealdir. Bu yöntem uzaktaki bir betiği içeriğini görmeden root olarak çalıştırdığı için, önce incelemek isterseniz Yöntem 2'yi kullanın.

#### Yöntem 2: İndir, incele, sonra çalıştır (önerilen)

```bash
curl -fsSLO https://raw.githubusercontent.com/KaanFerid/cupsfix/main/fix-cups.sh
less fix-cups.sh          # betiğin ne yaptığını okuyun
chmod +x fix-cups.sh
sudo ./fix-cups.sh --check   # önce etkilenip etkilenmediğini görün
sudo ./fix-cups.sh           # düzeltmeyi uygulayın
```

Yöntem 1 ile aynı sonucu verir, ancak betik root olarak çalışmadan önce gözden geçirebilirsiniz.

#### Yöntem 3: Depoyu klonlama

```bash
git clone https://github.com/KaanFerid/cupsfix.git
cd cupsfix
chmod +x fix-cups.sh
sudo ./fix-cups.sh
```

Yerel bir kopya tutmak istediğinizde kullanışlıdır; örneğin USB ile tahtalara taşımak veya birden fazla tahtada yeniden indirmeden çalıştırmak için.

#### Yöntem 4: Elle (betiksiz)

Aynı adımlar, elle yazılarak uygulanır. Ne olduğunu anlamak için veya hiçbir şey indirilemediğinde uygundur:

```bash
# 1. (İsteğe bağlı) mevcut yapılandırmayı yedekleyin
sudo cp -a /etc/cups/cupsd.conf /etc/cups/cupsd.conf.bak

# 2. Paketle gelen varsayılan yapılandırmayı geri yükleyin
sudo cp /usr/share/cups/cupsd.conf.default /etc/cups/cupsd.conf

# 3. CUPS'u yeniden başlatın
sudo systemctl restart cups
```

Elle yöntemde betiğin otomatik doğrulama ve geri alma adımları yoktur; sonucu aşağıdaki gibi kendiniz doğrulayın.

### Düzeltmeyi doğrulama

```bash
sudo cupsd -t                 # cupsd.conf dosyasını doğrular, hata vermemelidir
systemctl status cups         # "active (running)" görünmelidir
```

`cupsd -t` hâlâ hata veriyorsa, çıktısını ve CUPS sürümünüzü (`dpkg -l cups`) belirterek bir issue açın.

### Eski yapılandırmayı geri yükleme

Betik yedekleri zaman damgalı olarak saklar. Önce mevcut yedekleri listeleyin:

```bash
ls -l /etc/cups/cupsd.conf.bak*
```

Ardından istediğiniz yedeği geri yükleyin (dosya adını kendi yedeğinizle değiştirin):

```bash
sudo cp -a /etc/cups/cupsd.conf.bak.YYYYMMDD-SSDDSS /etc/cups/cupsd.conf
sudo systemctl restart cups
```

Eski dosya hâlâ yanlış yerleştirilmiş direktifleri içeriyorsa, `u11` üzerinde doğrulamanın yeniden başarısız olacağını ve CUPS'un başlamayacağını unutmayın.

---

<a id="english"></a>

## 🇬🇧 English

Fixes the broken `/etc/cups/cupsd.conf` on affected Pardus ETAP smartboards, which makes CUPS fail its configuration check after updating to `2.4.2-3+deb12u11`.

### The problem

On some ETAP boards, `/etc/cups/cupsd.conf` has been modified externally and no longer matches the packaged default. The following directives were found **outside** the `<Policy>` blocks they belong in:

- `JobPrivateAccess`
- `JobPrivateValues`
- `SubscriptionPrivateAccess`
- `SubscriptionPrivateValues`

| CUPS version | Behaviour |
|---|---|
| `2.4.2-3+deb12u9` | Reports the unknown directives as warnings, but treats the config as valid and keeps running. |
| `2.4.2-3+deb12u11` | Correctly treats them as a configuration error. `cupsd.conf` validation fails and the service does not start. |

**The `u11` package is not at fault.** The default configuration file is identical in `u9` and `u11`. The update simply exposed a corrupted config that `u9` used to tolerate.

### What the script does

1. Validates the current `cupsd.conf`. If it is valid, it **does nothing** (safe to re-run). "Unknown directive" warnings on `u9` also count as a problem.
2. Backs up the current config with a timestamp: `/etc/cups/cupsd.conf.bak.YYYYMMDD-HHMMSS`. Re-running never overwrites an earlier backup.
3. Replaces `/etc/cups/cupsd.conf` with the packaged default, `/usr/share/cups/cupsd.conf.default`, keeping the file's existing owner and permissions.
4. Validates the new file with `cupsd -t`. If validation fails, it **automatically restores the original file**.
5. Restarts the CUPS service and checks that it is running.

> ⚠️ **Heads up:** this resets CUPS to its default configuration. If a board has custom printer or access settings in `cupsd.conf`, re-apply them afterwards (the backup file is there for reference).

### Options

| Option | Description |
|---|---|
| `--check` | Only report whether the board is affected; change nothing. |
| `--force` | Restore the default even if the config looks valid. |
| `--help` | Show usage. |

**Exit codes:** `0` success or not affected · `1` error · `2` affected (only with `--check`)

### Ways to run it

Pick whichever fits your situation. All methods need `sudo` / root.

#### Method 1: One-liner (fastest)

Downloads and runs the script in one step:

```bash
curl -fsSL https://raw.githubusercontent.com/KaanFerid/cupsfix/main/fix-cups.sh | sudo bash
```

To pass options, use `bash -s --`:

```bash
curl -fsSL https://raw.githubusercontent.com/KaanFerid/cupsfix/main/fix-cups.sh | sudo bash -s -- --check
```

Best for a quick fix on a single board you trust the network on. Since this runs a remote script as root without you seeing it first, use Method 2 if you'd like to inspect it.

#### Method 2: Download, inspect, then run (recommended)

```bash
curl -fsSLO https://raw.githubusercontent.com/KaanFerid/cupsfix/main/fix-cups.sh
less fix-cups.sh             # read what it does
chmod +x fix-cups.sh
sudo ./fix-cups.sh --check   # see if the board is affected first
sudo ./fix-cups.sh           # apply the fix
```

Same result as Method 1, but you review the script before it runs as root.

#### Method 3: Clone the repository

```bash
git clone https://github.com/KaanFerid/cupsfix.git
cd cupsfix
chmod +x fix-cups.sh
sudo ./fix-cups.sh
```

Useful if you want to keep a local copy, for example to carry it to boards via USB or to run it on several boards without re-downloading.

#### Method 4: Manual (no script)

Exactly the same core steps, typed by hand. Good for understanding what is happening, or when you can't download anything:

```bash
# 1. (Optional) back up the current config
sudo cp -a /etc/cups/cupsd.conf /etc/cups/cupsd.conf.bak

# 2. Restore the packaged default
sudo cp /usr/share/cups/cupsd.conf.default /etc/cups/cupsd.conf

# 3. Restart CUPS
sudo systemctl restart cups
```

The manual method has none of the script's automatic validation and rollback, so verify the result yourself as shown below.

### Verify the fix

```bash
sudo cupsd -t                 # validates cupsd.conf, should report no errors
systemctl status cups         # should show "active (running)"
```

If `cupsd -t` still reports errors, open an issue and include its output together with your CUPS version (`dpkg -l cups`).

### Restore your old config

The script keeps timestamped backups. List them first:

```bash
ls -l /etc/cups/cupsd.conf.bak*
```

Then restore the one you want (replace the file name with your own backup):

```bash
sudo cp -a /etc/cups/cupsd.conf.bak.YYYYMMDD-HHMMSS /etc/cups/cupsd.conf
sudo systemctl restart cups
```

Note that on `u11` the old file will fail validation again, and CUPS will not start, if it still contains the misplaced directives.
