# Week Planner OB: iPhone'a kurulum (Mac gerekmez)

Derleme GitHub'ın bulut Mac'inde yapılır, uygulama TestFlight ile telefona gelir. Ücretli Apple Developer hesabı gerekir.

1. **API anahtarı:** App Store Connect > Kullanıcılar ve Erişim > Entegrasyonlar > App Store Connect API. "Admin" rolüyle bir anahtar gerekir.
2. **Sırlar:** GitHub deposunda Settings > Secrets and variables > Actions altına 4 sır ekle: `ASC_KEY_ID`, `ASC_ISSUER_ID`, `TEAM_ID`, `ASC_KEY_P8` (`.p8` dosyasının bütün metni). Bu bilgileri sohbete yazma.
3. **Kimlikler:** developer.apple.com > Certificates, Identifiers & Profiles > Identifiers:
   - App Groups: `group.com.oktayappdevv.hafta`
   - App IDs: `com.oktayappdevv.hafta` ve `com.oktayappdevv.hafta.widget`. İkisinde de App Groups özelliğini aç ve bu grubu seç. Widget listeyi bu grup üzerinden okur.
4. **Uygulama kaydı:** App Store Connect > Uygulamalar > + Yeni Uygulama, paket kimliği `com.oktayappdevv.hafta`. "Week Planner OB" adı doluysa başka bir ad yaz.
5. **Yükle:** GitHub > Actions > iPhone > Run workflow.
6. **Telefona al:** App Store Connect > TestFlight'ta kendini dahili test kullanıcısı yap, iPhone'da TestFlight'tan kur. Her sürüm 90 gün çalışır.
7. **Widget:** Uygulamayı bir kez aç. Ana ekrana uzun bas > + > "Week Planner OB" > büyük boy.

Yazı boyutları uygulamanın ayarlarından değişir.
