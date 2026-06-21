# luci-app-anytls

رابط LuCI برای راه‌اندازی کلاینت AnyTLS روی OpenWrt با استفاده از `sing-box` و روتینگ شفاف کل ترافیک.

[English documentation](README.md)

## قابلیت‌ها

- وارد کردن لینک `anytls://...`
- ساخت خودکار کانفیگ مناسب روتر برای `sing-box`
- دکمه‌های `Connect` و `Disconnect`
- نمایش وضعیت زنده سرویس
- نمایش زمان اتصال، RX، TX و مجموع ترافیک
- پینگ گرفتن از گوگل از سمت خود روتر
- اجرای خودکار بعد از ریبوت
- پشتیبانی از دو حالت `Global redirect` و `PBR compatible`
- معرفی اینترفیس TUN به صورت `network.anytls` برای `pbr`
- امکان Direct کردن دامنه‌ها و IPهای ایران
- امکان فعال کردن `insecure TLS` برای سرورهایی با زنجیره گواهی خراب

## وابستگی‌ها

این پکیج طوری تنظیم شده که مثل پکیج‌های مرسوم OpenWrt وابستگی‌هایش در زمان نصب توسط `opkg` بررسی و از فیدها نصب شوند.

وابستگی‌های مستقیم پکیج:

- `luci-base`
- `luci-lua-runtime`
- `luci-compat`
- `sing-box`

نکته‌ها:

- خود `sing-box` وابستگی‌های سطح پایین‌تری مثل `ca-bundle`، `kmod-tun` و `kmod-inet-diag` را از فیدهای OpenWrt می‌کشد.
- `ca-certificates` به صورت helper اختیاری توسط runtime installer نصب می‌شود و dependency سخت پکیج نیست.
- اگر در زمان اجرا هنوز چیزی کم باشد، اسکریپت `/usr/libexec/anytls/install_singbox.sh` تلاش می‌کند کمبودها را با `opkg` یا `apk` نصب کند.

## نصب روی روتر

1. مطمئن شوید فیدهای OpenWrt روی روتر فعال و قابل دسترس هستند.
2. فایل IPK را روی روتر آپلود کنید.
3. نصب را انجام دهید:

```sh
opkg install /tmp/luci-app-anytls_*.ipk
```

اگر فیدها سالم باشند، وابستگی‌های لازم هم همراه پکیج نصب می‌شوند.

بعد از نصب:

1. وارد LuCI شوید.
2. به `Services -> AnyTLS` بروید.
3. لینک AnyTLS را وارد کنید.
4. `Save & Apply` را بزنید.
5. روی `Connect` بزنید.

## نصب در Buildroot

دایرکتوری پکیج را داخل سورس OpenWrt کپی کنید:

```sh
cp -r luci-app-anytls package/
make menuconfig
```

سپس این گزینه را انتخاب کنید:

```text
LuCI  --->
  3. Applications  --->
    <*> luci-app-anytls
```

## روش کار

- تنظیمات در `/etc/config/anytls` ذخیره می‌شوند.
- سرویس `/etc/init.d/anytls` فایل `/var/etc/anytls-sing-box.json` را می‌سازد.
- `sing-box` با TUN inbound و قوانین transparent routing اجرا می‌شود.
- در حالت `Global redirect` تمام ترافیک روتر از AnyTLS عبور می‌کند مگر Ruleهای direct.
- در حالت `PBR compatible` اینترفیس TUN برای ruleهای `pbr` در دسترس باقی می‌ماند.
- دکمه `Connect` یک stop/start تمیز انجام می‌دهد تا تنظیمات جدید واقعاً اعمال شوند.

## Direct ایران

اگر گزینه `Direct Iran traffic` فعال باشد، کانفیگ تولیدی Rule Setهای ایران از ریپوی `Chocolate4U/Iran-sing-box-rules` را دانلود می‌کند و دامنه‌ها و IPهای ایرانی را مستقیم route می‌کند.

منابع فعلی Rule Set:

- `https://raw.githubusercontent.com/Chocolate4U/Iran-sing-box-rules/rule-set/geosite-ir.srs`
- `https://raw.githubusercontent.com/Chocolate4U/Iran-sing-box-rules/rule-set/geoip-ir.srs`

## عیب‌یابی

### صفحه LuCI باز نمی‌شود یا خطای Lua/CBI می‌دهد

معمولاً یعنی `luci-lua-runtime` یا `luci-compat` نصب نشده‌اند یا نصب dependencyها از فیدها شکست خورده است.

```sh
opkg update
opkg install luci-lua-runtime luci-compat
```

### سرویس وصل می‌شود و سریع قطع می‌شود

این دستورها را چک کنید:

```sh
/etc/init.d/anytls status
logread -e anytls -e sing-box | tail -n 100
```

### خطای TLS verification می‌گیرید

اگر زنجیره گواهی سرور ناقص یا خراب است، گزینه `Allow insecure TLS` را در LuCI فعال کنید یا `&insecure=1` به لینک اضافه کنید.

### سایت‌های ایرانی هنوز مستقیم باز نمی‌شوند

بعد از اعمال تنظیمات، سرویس را ری‌استارت کنید:

```sh
/etc/init.d/anytls stop
FORCE=1 /etc/init.d/anytls start
```

بعد بررسی کنید Rule Setها داخل کانفیگ آمده باشند:

```sh
grep -n 'geosite-ir\|geoip-ir' /var/etc/anytls-sing-box.json
```

## نکات انتشار عمومی

- این پروژه برای انتشار عمومی در گیت‌هاب امن است.
- لینک واقعی، پسورد، کانفیگ runtime تولیدشده، یا اسکرین‌شات دارای اطلاعات واقعی را منتشر نکنید.
- مثال‌ها را همیشه sanitize کنید.

## لایسنس

MIT
