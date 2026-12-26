package ir.noorzekr.app

import android.os.Bundle
import org.json.JSONArray
import org.json.JSONObject
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Add
import androidx.compose.material.icons.rounded.ArrowBack
import androidx.compose.material.icons.rounded.Check
import androidx.compose.material.icons.rounded.DarkMode
import androidx.compose.material.icons.rounded.Edit
import androidx.compose.material.icons.rounded.Delete
import androidx.compose.material.icons.rounded.LightMode
import androidx.compose.material.icons.rounded.Refresh
import androidx.compose.material.icons.rounded.Settings
import androidx.compose.material.icons.rounded.Spa
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

private enum class AppPage { COUNTER, LIBRARY, QURAN }

class MainActivity : ComponentActivity() {
 override fun onCreate(savedInstanceState: Bundle?) {
  super.onCreate(savedInstanceState)
  val prefs=getSharedPreferences("noor_zekr", MODE_PRIVATE)
  setContent {
   var language by remember { mutableStateOf(prefs.getString("language","fa") ?: "fa") }
   var dark by remember { mutableStateOf(prefs.getBoolean("dark",true)) }
   var count by remember { mutableIntStateOf(prefs.getInt("count",0)) }
   var tasbihStage by remember { mutableIntStateOf(prefs.getInt("tasbih_stage",0).coerceIn(0,2)) }
   var target by remember { mutableIntStateOf(prefs.getInt("target",100)) }
   var unlimited by remember { mutableStateOf(prefs.getBoolean("unlimited",false)) }
   var customTargetText by remember { mutableStateOf(prefs.getInt("target",100).toString()) }
   var selectedId by remember { mutableStateOf(prefs.getString("selected","salawat") ?: "salawat") }
   var customItems by remember { mutableStateOf(loadCustomDhikrs(prefs)) }
   var page by remember { mutableStateOf(AppPage.COUNTER) }
   var showAdd by remember { mutableStateOf(false) }
   var editingDhikr by remember { mutableStateOf<Dhikr?>(null) }
   var showSettings by remember { mutableStateOf(false) }
   val allItems=DhikrCatalog.defaults+customItems
   val selected=allItems.firstOrNull{it.id==selectedId} ?: DhikrCatalog.defaults.first()
   val isTasbih=selectedId=="tasbih_fatima"
   val tasbihTargets=listOf(34,33,33)
   val tasbihPhrases=listOf("اللَّهُ أَكْبَرُ","الْحَمْدُ لِلَّهِ","سُبْحَانَ اللَّهِ")
   val activeTarget=if(isTasbih) tasbihTargets[tasbihStage] else target
   val activeArabic=if(isTasbih) tasbihPhrases[tasbihStage] else selected.arabic
   val incrementCount:()->Unit = {
    if(isTasbih) {
     if(count+1>=activeTarget) {
      count=0
      tasbihStage=(tasbihStage+1)%3
      prefs.edit().putInt("count",0).putInt("tasbih_stage",tasbihStage).apply()
     } else { count++;prefs.edit().putInt("count",count).apply() }
    } else { count++;prefs.edit().putInt("count",count).apply() }
   }
   val progress by animateFloatAsState(if(unlimited&&!isTasbih) 0f else (count.toFloat()/activeTarget.coerceAtLeast(1)).coerceIn(0f,1f),label="progress")
   val scheme=if(dark) darkColorScheme(primary=Color(0xFFD8B66A),secondary=Color(0xFF9BC9B4),background=Color(0xFF0D1916),surface=Color(0xFF182823),surfaceVariant=Color(0xFF223831),onBackground=Color(0xFFF4F0E5),onSurface=Color(0xFFF4F0E5))
    else lightColorScheme(primary=Color(0xFF176B57),secondary=Color(0xFFB18A43),background=Color(0xFFF5F2E9),surface=Color(0xFFFFFEFA),surfaceVariant=Color(0xFFE9EEE6),onBackground=Color(0xFF1B2925),onSurface=Color(0xFF1B2925))
   MaterialTheme(colorScheme=scheme) {
    Scaffold(containerColor=scheme.background,bottomBar={
     NavigationBar(containerColor=scheme.surface) {
      NavigationBarItem(selected=page==AppPage.COUNTER,onClick={page=AppPage.COUNTER},icon={Text("◉",fontSize=20.sp)},label={Text(if(language=="en") "Counter" else if(language=="ar") "العداد" else "ذکرشمار")})
      NavigationBarItem(selected=page==AppPage.LIBRARY,onClick={page=AppPage.LIBRARY},icon={Icon(Icons.Rounded.Spa,null)},label={Text(if(language=="en") "Dhikr" else if(language=="ar") "الأذكار" else "اذکار")})
      NavigationBarItem(selected=page==AppPage.QURAN,onClick={page=AppPage.QURAN},icon={Text("۞",fontSize=22.sp)},label={Text(if(language=="en") "Quran" else if(language=="ar") "القرآن" else "قرآن")})
     }
    }) { padding ->
     Column(Modifier.fillMaxSize().padding(padding).padding(horizontal=20.dp)) {
      if(page!=AppPage.QURAN) Row(Modifier.fillMaxWidth().padding(top=14.dp,bottom=12.dp),verticalAlignment=Alignment.CenterVertically) {
       if(page==AppPage.LIBRARY) IconButton(onClick={page=AppPage.COUNTER}) { Icon(Icons.Rounded.ArrowBack,contentDescription="Back") }
       Column(Modifier.weight(1f)) {
        Text(if(language=="fa") "نورِ ذکر" else if(language=="ar") "نور الذكر" else "Noor Dhikr",fontSize=24.sp,fontWeight=FontWeight.Bold)
        Text(if(page==AppPage.LIBRARY) { if(language=="en") "Choose a remembrance" else if(language=="ar") "اختر ذكراً" else "ذکر موردنظرت را انتخاب کن" } else { if(language=="en") "A moment of remembrance" else if(language=="ar") "لحظة للذكر والطمأنينة" else "لحظه‌ای برای یاد خدا" },color=scheme.onSurface.copy(alpha=.62f),fontSize=12.sp)
       }
       IconButton(onClick={dark=!dark;prefs.edit().putBoolean("dark",dark).apply()}) { Icon(if(dark) Icons.Rounded.LightMode else Icons.Rounded.DarkMode,contentDescription="Theme") }
       IconButton(onClick={showSettings=true}) { Icon(Icons.Rounded.Settings,contentDescription="Settings") }
      }
      if(page==AppPage.QURAN) {
       QuranScreen(language=language,prefs=prefs,modifier=Modifier.fillMaxSize())
      } else if(page==AppPage.COUNTER) {
       Spacer(Modifier.height(8.dp))
       Card(colors=CardDefaults.cardColors(containerColor=scheme.surface),shape=RoundedCornerShape(30.dp),modifier=Modifier.fillMaxWidth().weight(1f)) {
        BoxWithConstraints(Modifier.fillMaxSize().padding(horizontal=18.dp, vertical=10.dp)) {
         val ringSize = minOf(230.dp, maxHeight * 0.48f, maxWidth * 0.78f)
         Column(modifier=Modifier.fillMaxSize(),horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.SpaceEvenly) {
          Text(if(language=="fa") "ذکرِ در حال تکرار" else if(language=="ar") "الذكر الحالي" else "CURRENT DHIKR",color=scheme.primary,fontSize=11.sp,fontWeight=FontWeight.Bold,letterSpacing=1.2.sp)
          Column(horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.spacedBy(5.dp)) {
           Text(activeArabic,fontSize=if(isTasbih) 29.sp else 26.sp,lineHeight=40.sp,textAlign=TextAlign.Center,fontWeight=FontWeight.Medium,maxLines=2)
           Text(if(isTasbih) {
            if(language=="fa") listOf("۳۴ مرتبه الله‌اکبر","۳۳ مرتبه الحمدلله","۳۳ مرتبه سبحان‌الله")[tasbihStage]
            else if(language=="ar") listOf("٣٤ مرة الله أكبر","٣٣ مرة الحمد لله","٣٣ مرة سبحان الله")[tasbihStage]
            else listOf("34 times Allahu Akbar","33 times Alhamdulillah","33 times SubhanAllah")[tasbihStage]
           } else if(language=="fa") selected.meaningFa else if(language=="ar") selected.meaningAr else selected.meaningEn,color=scheme.onSurface.copy(alpha=.62f),fontSize=11.sp,textAlign=TextAlign.Center,maxLines=2)
          }
          Box(contentAlignment=Alignment.Center,modifier=Modifier.size(ringSize).clip(CircleShape).background(scheme.surfaceVariant).clickable { incrementCount() }) {
           Canvas(Modifier.fillMaxSize().padding(7.dp)) {
            val sw=11.dp.toPx()
            drawCircle(color=scheme.primary.copy(alpha=.13f),style=Stroke(width=sw))
            if(!unlimited || isTasbih) drawArc(color=scheme.primary,startAngle=-90f,sweepAngle=360f*progress,useCenter=false,style=Stroke(width=sw,cap=StrokeCap.Round))
           }
           Column(horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.Center) {
            Text(count.toString(),fontSize=58.sp,fontWeight=FontWeight.Light,letterSpacing=1.sp)
            Text(if(language=="en") "COUNT" else if(language=="ar") "العدد" else "شمارش",fontSize=11.sp,color=scheme.onSurface.copy(alpha=.6f),letterSpacing=2.sp)
            Spacer(Modifier.height(3.dp))
            Text(if(unlimited&&!isTasbih) "∞" else "${(progress*100).toInt()}%",fontSize=12.sp,color=scheme.primary,fontWeight=FontWeight.SemiBold)
           }
          }
          Text(if(isTasbih) { if(language=="fa") "مرحله ${tasbihStage+1} از ۳ • هدف $activeTarget" else if(language=="ar") "المرحلة ${tasbihStage+1} من ٣ • الهدف $activeTarget" else "Step ${tasbihStage+1} of 3 • Target $activeTarget" } else if(unlimited) { if(language=="fa") "بدون محدودیت" else if(language=="ar") "بلا حدود" else "No limit" } else if(language=="fa") "هدف $target مرتبه" else if(language=="ar") "الهدف $target" else "Target: $target",color=scheme.onSurface.copy(alpha=.65f),fontSize=12.sp)
          OutlinedButton(onClick={count=0;if(isTasbih)tasbihStage=0;prefs.edit().putInt("count",0).putInt("tasbih_stage",0).apply()},modifier=Modifier.height(44.dp),contentPadding=PaddingValues(horizontal=20.dp)) {
           Icon(Icons.Rounded.Refresh,contentDescription=null,modifier=Modifier.size(17.dp))
           Spacer(Modifier.width(6.dp))
           Text(if(language=="en") "Reset" else if(language=="ar") "تصفير" else "ریست",fontSize=12.sp)
          }
         }
        }
       }
       Spacer(Modifier.height(14.dp))
       OutlinedCard(modifier=Modifier.fillMaxWidth().clickable { page=AppPage.LIBRARY },shape=RoundedCornerShape(18.dp),colors=CardDefaults.outlinedCardColors(containerColor=scheme.surface)) {
        Row(Modifier.fillMaxWidth().padding(16.dp),verticalAlignment=Alignment.CenterVertically) {
         Icon(Icons.Rounded.Spa,null,tint=scheme.primary,modifier=Modifier.size(26.dp));Spacer(Modifier.width(12.dp))
         Column(Modifier.weight(1f)) {
          Text(if(language=="en") "Dhikr library" else if(language=="ar") "مكتبة الأذكار" else "کتابخانه اذکار",fontWeight=FontWeight.Bold)
          Text(if(language=="en") "Browse and choose a dhikr" else if(language=="ar") "تصفح واختر ذكراً" else "مشاهده فهرست و انتخاب ذکر",fontSize=11.sp,color=scheme.onSurface.copy(alpha=.6f))
         }
         Text("›",fontSize=28.sp,color=scheme.primary)
        }
       }
       Spacer(Modifier.height(8.dp))
      } else {
       Row(Modifier.fillMaxWidth().padding(bottom=12.dp),verticalAlignment=Alignment.CenterVertically) {
        Text(if(language=="en") "${allItems.size} remembrances" else if(language=="ar") "${allItems.size} أذكار" else "${allItems.size} ذکر",modifier=Modifier.weight(1f),fontSize=12.sp,color=scheme.onSurface.copy(alpha=.6f))
        FilledTonalButton(onClick={showAdd=true}) { Icon(Icons.Rounded.Add,null);Spacer(Modifier.width(5.dp));Text(if(language=="en") "Add dhikr" else if(language=="ar") "إضافة ذكر" else "ذکر جدید") }
       }
       LazyColumn(modifier=Modifier.weight(1f),contentPadding=PaddingValues(bottom=18.dp),verticalArrangement=Arrangement.spacedBy(11.dp)) {
        items(allItems,key={it.id}) { item ->
         Card(modifier=Modifier.fillMaxWidth().clickable {
          selectedId=item.id;count=0;target=item.target;unlimited=false;tasbihStage=0;page=AppPage.COUNTER
          prefs.edit().putString("selected",selectedId).putInt("count",0).putInt("target",target).putBoolean("unlimited",false).putInt("tasbih_stage",0).apply()
         },colors=CardDefaults.cardColors(containerColor=if(item.id==selectedId) scheme.primary.copy(alpha=.15f) else scheme.surface),shape=RoundedCornerShape(20.dp),border=if(item.id==selectedId) BorderStroke(1.dp,scheme.primary.copy(alpha=.5f)) else null) {
          Column(Modifier.fillMaxWidth().padding(18.dp)) {
           Row(verticalAlignment=Alignment.CenterVertically) {
            Column(Modifier.weight(1f)) {
             Text(if(language=="en") item.en else if(language=="ar") item.ar else item.fa,fontWeight=FontWeight.Bold,fontSize=16.sp)
             Text(if(language=="en") "Suggested count: ${item.target}" else if(language=="ar") "العدد المقترح: ${item.target}" else "تعداد پیشنهادی: ${item.target}",fontSize=11.sp,color=scheme.onSurface.copy(alpha=.55f))
            }
            if(item.custom) {
             IconButton(onClick={editingDhikr=item}) { Icon(Icons.Rounded.Edit,contentDescription=if(language=="en") "Edit dhikr" else "ویرایش ذکر",tint=scheme.primary) }
            } else if(item.id==selectedId) Icon(Icons.Rounded.Check,contentDescription="Selected",tint=scheme.primary)
           }
           Spacer(Modifier.height(14.dp))
           Text(item.arabic,fontSize=23.sp,lineHeight=40.sp,textAlign=TextAlign.Center,modifier=Modifier.fillMaxWidth())
           Spacer(Modifier.height(8.dp))
           Text(if(language=="en") item.meaningEn else if(language=="ar") item.meaningAr else item.meaningFa,fontSize=12.sp,color=scheme.onSurface.copy(alpha=.68f),lineHeight=20.sp)
          }
         }
        }
       }
      }
     }
    }
    if(showAdd) AddDhikrDialog(language,initial=null,onDismiss={showAdd=false},onSave={ item ->
     customItems=customItems+item
     saveCustomDhikrs(prefs,customItems)
     selectedId=item.id;count=0;target=item.target
     prefs.edit().putString("selected",selectedId).putInt("count",0).putInt("target",target).apply()
     showAdd=false;page=AppPage.COUNTER
    })
    editingDhikr?.let { editing ->
     AddDhikrDialog(language,initial=editing,onDismiss={editingDhikr=null},onSave={ updated ->
      customItems=customItems.map { if(it.id==editing.id) updated else it }
      saveCustomDhikrs(prefs,customItems)
      editingDhikr=null
     },onDelete={
      customItems=customItems.filterNot { it.id==editing.id }
      saveCustomDhikrs(prefs,customItems)
      if(selectedId==editing.id) {
       selectedId=DhikrCatalog.defaults.first().id
       count=0;target=DhikrCatalog.defaults.first().target
       prefs.edit().putString("selected",selectedId).putInt("count",0).putInt("target",target).apply()
      }
      editingDhikr=null
     })
    }
    if(showSettings) AlertDialog(onDismissRequest={showSettings=false},title={Text(if(language=="en") "Settings" else if(language=="ar") "الإعدادات" else "تنظیمات")},text={
     Column(verticalArrangement=Arrangement.spacedBy(12.dp)) {
      Text(if(language=="en") "App language" else if(language=="ar") "لغة التطبيق" else "زبان برنامه")
      Row(horizontalArrangement=Arrangement.spacedBy(5.dp)) {
       listOf("fa" to "فارسی","ar" to "العربية","en" to "English").forEach { pair ->
        FilterChip(selected=language==pair.first,onClick={language=pair.first;prefs.edit().putString("language",language).apply()},label={Text(pair.second)})
       }
      }
      Text(if(language=="en") "Target count" else if(language=="ar") "العدد المستهدف" else "هدف شمارش")
      Row(horizontalArrangement=Arrangement.spacedBy(6.dp),verticalAlignment=Alignment.CenterVertically) {
       listOf(33,100,500).forEach { value -> FilterChip(selected=!unlimited&&target==value,onClick={target=value;unlimited=false;customTargetText=value.toString();prefs.edit().putInt("target",target).putBoolean("unlimited",false).apply()},label={Text(value.toString())}) }
       FilterChip(selected=unlimited,onClick={unlimited=true;prefs.edit().putBoolean("unlimited",true).apply()},label={Text(if(language=="fa") "نامحدود" else if(language=="ar") "بلا حدود" else "Unlimited")})
      }
      OutlinedTextField(value=customTargetText,onValueChange={customTargetText=it.filter{c->c.isDigit()}.take(7)},label={Text(if(language=="fa") "هدف دلخواه" else if(language=="ar") "هدف مخصص" else "Custom target")},singleLine=true)
      TextButton(onClick={
       customTargetText.toIntOrNull()?.takeIf{it>0}?.let { target=it;unlimited=false;prefs.edit().putInt("target",target).putBoolean("unlimited",false).apply() }
      }) { Text(if(language=="fa") "ثبت هدف دلخواه" else if(language=="ar") "حفظ الهدف" else "Save custom target") }
     }
    },confirmButton={TextButton(onClick={showSettings=false}){Text(if(language=="en") "Done" else if(language=="ar") "تم" else "بستن")}})
   }
  }
 }
}

private fun loadCustomDhikrs(prefs: android.content.SharedPreferences): List<Dhikr> {
 return try {
  val array=JSONArray(prefs.getString("custom_dhikr_json","[]") ?: "[]")
  (0 until array.length()).mapNotNull { i ->
   val o=array.optJSONObject(i) ?: return@mapNotNull null
   Dhikr(
    id=o.optString("id"),arabic=o.optString("arabic"),fa=o.optString("fa"),en=o.optString("en"),
    meaningFa=o.optString("meaningFa"),meaningEn=o.optString("meaningEn"),target=o.optInt("target",100).coerceAtLeast(1),
    custom=true,ar=o.optString("ar",o.optString("fa")),meaningAr=o.optString("meaningAr",o.optString("meaningFa"))
   ).takeIf { it.id.isNotBlank() && it.arabic.isNotBlank() }
  }
 } catch (_:Exception) { emptyList() }
}

private fun saveCustomDhikrs(prefs: android.content.SharedPreferences,items:List<Dhikr>) {
 val array=JSONArray()
 items.forEach { d ->
  array.put(JSONObject().put("id",d.id).put("arabic",d.arabic).put("fa",d.fa).put("en",d.en)
   .put("meaningFa",d.meaningFa).put("meaningEn",d.meaningEn).put("target",d.target)
   .put("ar",d.ar).put("meaningAr",d.meaningAr))
 }
 prefs.edit().putString("custom_dhikr_json",array.toString()).apply()
}

@Composable
private fun AddDhikrDialog(
 language:String,
 initial:Dhikr?=null,
 onDismiss:()->Unit,
 onSave:(Dhikr)->Unit,
 onDelete:(()->Unit)?=null
) {
 var title by remember(initial?.id) { mutableStateOf(initial?.fa ?: "") }
 var titleArabic by remember(initial?.id) { mutableStateOf(initial?.ar ?: "") }
 var titleEnglish by remember(initial?.id) { mutableStateOf(initial?.en ?: "") }
 var arabic by remember(initial?.id) { mutableStateOf(initial?.arabic ?: "") }
 var meaning by remember(initial?.id) { mutableStateOf(initial?.meaningFa ?: "") }
 var meaningArabic by remember(initial?.id) { mutableStateOf(initial?.meaningAr ?: "") }
 var meaningEnglish by remember(initial?.id) { mutableStateOf(initial?.meaningEn ?: "") }
 var targetText by remember(initial?.id) { mutableStateOf((initial?.target ?: 100).toString()) }
 AlertDialog(
 modifier=Modifier.widthIn(max=520.dp),
 onDismissRequest=onDismiss,
 title={Text(if(initial!=null) { if(language=="en") "Edit personal dhikr" else if(language=="ar") "تعديل الذكر" else "ویرایش ذکر شخصی" } else if(language=="en") "Add personal dhikr" else if(language=="ar") "إضافة ذكر" else "افزودن ذکر شخصی")},
 text={
  Column(
   modifier=Modifier.fillMaxWidth().heightIn(max=390.dp).verticalScroll(rememberScrollState()),
   verticalArrangement=Arrangement.spacedBy(10.dp)
  ) {
   OutlinedTextField(value=title,onValueChange={title=it},modifier=Modifier.fillMaxWidth(),label={Text("عنوان فارسی")},singleLine=true)
   OutlinedTextField(value=titleArabic,onValueChange={titleArabic=it},modifier=Modifier.fillMaxWidth(),label={Text("عنوان عربی")},singleLine=true)
   OutlinedTextField(value=titleEnglish,onValueChange={titleEnglish=it},modifier=Modifier.fillMaxWidth(),label={Text("English title")},singleLine=true)
   OutlinedTextField(value=arabic,onValueChange={arabic=it},modifier=Modifier.fillMaxWidth(),label={Text(if(language=="en") "Arabic text" else "متن عربی")},minLines=2,maxLines=3)
   OutlinedTextField(value=meaning,onValueChange={meaning=it},modifier=Modifier.fillMaxWidth(),label={Text("ترجمهٔ فارسی")},minLines=2,maxLines=3)
   OutlinedTextField(value=meaningArabic,onValueChange={meaningArabic=it},modifier=Modifier.fillMaxWidth(),label={Text("الترجمة العربية")},minLines=2,maxLines=3)
   OutlinedTextField(value=meaningEnglish,onValueChange={meaningEnglish=it},modifier=Modifier.fillMaxWidth(),label={Text("English translation")},minLines=2,maxLines=3)
   OutlinedTextField(value=targetText,onValueChange={targetText=it.filter{c->c.isDigit()}.take(5)},modifier=Modifier.fillMaxWidth(),label={Text(if(language=="en") "Target" else "هدف شمارش")},singleLine=true)
  }
 },confirmButton={TextButton(enabled=title.isNotBlank()&&arabic.isNotBlank(),onClick={
  val n=targetText.toIntOrNull()?.takeIf{it>0}?:100
  val id=initial?.id ?: "custom_"+System.currentTimeMillis()
  onSave(Dhikr(id,arabic.trim(),title.trim(),titleEnglish.ifBlank{title}.trim(),meaning.trim(),meaningEnglish.trim(),n,true,titleArabic.ifBlank{title}.trim(),meaningArabic.ifBlank{meaning}.trim()))
 }){Text(if(language=="en") "Save" else "ذخیره")}},
 dismissButton={
  Row {
   if(initial!=null && onDelete!=null) TextButton(onClick=onDelete){Text(if(language=="en") "Delete" else if(language=="ar") "حذف" else "حذف",color=MaterialTheme.colorScheme.error)}
   TextButton(onClick=onDismiss){Text(if(language=="en") "Cancel" else "انصراف")}
  }
 })
}
