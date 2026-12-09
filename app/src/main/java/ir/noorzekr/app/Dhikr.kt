package ir.noorzekr.app

data class Dhikr(
 val id:String,
 val arabic:String,
 val fa:String,
 val en:String,
 val meaningFa:String,
 val meaningEn:String,
 val target:Int=100,
 val custom:Boolean=false,
 val ar:String=fa,
 val meaningAr:String=meaningFa
)

object DhikrCatalog {
 val defaults=listOf(
  Dhikr("salawat","اللَّهُمَّ صَلِّ عَلَىٰ مُحَمَّدٍ وَآلِ مُحَمَّدٍ","صلوات","Salawat","خدایا بر محمد و خاندان محمد درود فرست","O Allah, bless Muhammad and the family of Muhammad",ar="الصلاة على النبي وآله",meaningAr="اللهم صلِّ على محمد وآل محمد"),
  Dhikr("istighfar","أَسْتَغْفِرُ اللَّهَ رَبِّي وَأَتُوبُ إِلَيْهِ","استغفار","Istighfar","از خداوند، پروردگارم، آمرزش می‌خواهم و به سوی او بازمی‌گردم","I seek forgiveness from Allah, my Lord, and repent to Him",ar="الاستغفار",meaningAr="أطلب المغفرة من الله ربي وأتوب إليه"),
  Dhikr("subhanallah","سُبْحَانَ اللَّهِ","سبحان‌الله","SubhanAllah","خداوند پاک و منزّه است","Glory be to Allah",ar="سبحان الله",meaningAr="تنزيه الله عن كل نقص"),
  Dhikr("alhamdulillah","الْحَمْدُ لِلَّهِ","الحمدلله","Alhamdulillah","همه ستایش‌ها مخصوص خداوند است","All praise is for Allah",ar="الحمد لله",meaningAr="الثناء والشكر لله"),
  Dhikr("allahuakbar","اللَّهُ أَكْبَرُ","الله‌اکبر","Allahu Akbar","خداوند بزرگ‌تر است","Allah is the Greatest",ar="الله أكبر",meaningAr="الله أعظم من كل شيء"),
  Dhikr("hasbunallah","حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ","حسبنا الله","HasbunAllah","خدا ما را کافی است و او بهترین کارساز است","Allah is sufficient for us, and He is the best disposer of affairs",ar="حسبنا الله",meaningAr="الله كافينا وهو خير من نتوكل عليه"),
  Dhikr("la_ilaha","لَا إِلَٰهَ إِلَّا اللَّهُ","لا اله الا الله","La ilaha illa Allah","معبودی جز خداوند نیست","There is no deity except Allah",ar="لا إله إلا الله",meaningAr="لا معبود بحق إلا الله"),
  Dhikr("tasbih_fatima","اللَّهُ أَكْبَرُ ٣٤ • الْحَمْدُ لِلَّهِ ٣٣ • سُبْحَانَ اللَّهِ ٣٣","تسبیحات حضرت زهرا (س)","Tasbih of Fatimah","۳۴ مرتبه الله‌اکبر، ۳۳ مرتبه الحمدلله و ۳۳ مرتبه سبحان‌الله","34 Allahu Akbar, 33 Alhamdulillah, 33 SubhanAllah",ar="تسبيح فاطمة الزهراء",meaningAr="٣٤ مرة الله أكبر، و٣٣ مرة الحمد لله، و٣٣ مرة سبحان الله"),
  Dhikr("ayat_kursi","اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ","ذکر آیت‌الکرسی","Ayat al-Kursi","خداوندی جز او نیست؛ زنده و برپادارنده است","Allah, there is no deity except Him, the Ever-Living",1,ar="آية الكرسي",meaningAr="الله لا إله إلا هو الحي القيوم")
 )
}
