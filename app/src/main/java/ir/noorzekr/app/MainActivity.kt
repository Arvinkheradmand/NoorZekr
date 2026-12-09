package ir.noorzekr.app

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Add
import androidx.compose.material.icons.rounded.Check
import androidx.compose.material.icons.rounded.DarkMode
import androidx.compose.material.icons.rounded.LightMode
import androidx.compose.material.icons.rounded.Refresh
import androidx.compose.material.icons.rounded.Settings
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

class MainActivity : ComponentActivity() {
 override fun onCreate(savedInstanceState: Bundle?) {
  super.onCreate(savedInstanceState)
  val prefs=getSharedPreferences("noor_zekr", MODE_PRIVATE)
  setContent {
   var language by remember { mutableStateOf(prefs.getString("language","fa") ?: "fa") }
   var dark by remember { mutableStateOf(prefs.getBoolean("dark",true)) }
   var count by remember { mutableIntStateOf(prefs.getInt("count",0)) }
   var target by remember { mutableIntStateOf(prefs.getInt("target",100)) }
   var selectedId by remember { mutableStateOf(prefs.getString("selected","salawat") ?: "salawat") }
   var customItems by remember { mutableStateOf(emptyList<Dhikr>()) }
   var showAdd by remember { mutableStateOf(false) }
   var showSettings by remember { mutableStateOf(false) }
   val allItems=DhikrCatalog.defaults+customItems
   val selected=allItems.firstOrNull{it.id==selectedId} ?: DhikrCatalog.defaults.first()
   val progress by animateFloatAsState((count.toFloat()/target.coerceAtLeast(1)).coerceIn(0f,1f), label="progress")
   val rtl=language!="en"
   val scheme=if(dark) darkColorScheme(primary=Color(0xFFD8B66A),secondary=Color(0xFF9BC9B4),background=Color(0xFF101A19),surface=Color(0xFF1A2926),onBackground=Color(0xFFF3F0E7),onSurface=Color(0xFFF3F0E7))
    else lightColorScheme(primary=Color(0xFF176B57),secondary=Color(0xFFB18A43),background=Color(0xFFF5F2E9),surface=Color.White,onBackground=Color(0xFF1B2925),onSurface=Color(0xFF1B2925))
   MaterialTheme(colorScheme=scheme) {
    CompositionLocalProvider(LocalLayoutDirection provides if(rtl) LayoutDirection.Rtl else LayoutDirection.Ltr) {
     Scaffold(containerColor=scheme.background) { padding ->
      Column(Modifier.fillMaxSize().padding(padding).padding(horizontal=20.dp)) {
       Row(Modifier.fillMaxWidth().padding(top=16.dp,bottom=14.dp),verticalAlignment=Alignment.CenterVertically) {
        Column(Modifier.weight(1f)) {
         Text(if(language=="fa") "نورِ ذکر" else if(language=="ar") "نور الذكر" else "Noor Dhikr",fontSize=25.sp,fontWeight=FontWeight.Bold)
         Text(if(language=="en") "A moment of remembrance" else if(language=="ar") "لحظة للذكر والطمأنينة" else "لحظه‌ای برای یاد خدا",color=scheme.onSurface.copy(alpha=.62f),fontSize=12.sp)
        }
        IconButton(onClick={dark=!dark;prefs.edit().putBoolean("dark",dark).apply()}) { Icon(if(dark) Icons.Rounded.LightMode else Icons.Rounded.DarkMode,contentDescription="Theme") }
        IconButton(onClick={showSettings=true}) { Icon(Icons.Rounded.Settings,contentDescription="Settings") }
       }
       Card(colors=CardDefaults.cardColors(containerColor=scheme.surface),shape=RoundedCornerShape(28.dp),modifier=Modifier.fillMaxWidth()) {
        Column(Modifier.fillMaxWidth().padding(20.dp),horizontalAlignment=Alignment.CenterHorizontally) {
         Text(if(language=="fa") "ذکر انتخاب‌شده" else if(language=="ar") "الذكر المختار" else "SELECTED DHIKR",color=scheme.primary,fontSize=11.sp,fontWeight=FontWeight.Bold)
         Spacer(Modifier.height(14.dp))
         Text(selected.arabic,fontSize=24.sp,lineHeight=40.sp,textAlign=TextAlign.Center,fontWeight=FontWeight.Medium)
         Spacer(Modifier.height(8.dp))
         Text(if(language=="fa") selected.meaningFa else if(language=="ar") selected.fa else selected.meaningEn,color=scheme.onSurface.copy(alpha=.65f),fontSize=12.sp,textAlign=TextAlign.Center)
         Spacer(Modifier.height(20.dp))
         Box(contentAlignment=Alignment.Center,modifier=Modifier.size(176.dp).clip(CircleShape).background(scheme.background).clickable {
          count++;prefs.edit().putInt("count",count).apply()
         }) {
          CircularProgressIndicator(progress=progress,modifier=Modifier.fillMaxSize().padding(7.dp),strokeWidth=7.dp,trackColor=scheme.primary.copy(alpha=.12f),color=scheme.primary)
          Column(horizontalAlignment=Alignment.CenterHorizontally) {
           Text(count.toString(),fontSize=46.sp,fontWeight=FontWeight.Light)
           Text(if(language=="en") "COUNT" else if(language=="ar") "العدد" else "شمارش",fontSize=10.sp,color=scheme.onSurface.copy(alpha=.6f))
          }
         }
         Spacer(Modifier.height(12.dp))
         Text((progress*100).toInt().toString()+"%  •  "+target,color=scheme.primary,fontSize=12.sp,fontWeight=FontWeight.SemiBold)
         Spacer(Modifier.height(12.dp))
         Row(verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(10.dp)) {
          OutlinedButton(onClick={count=(count-1).coerceAtLeast(0);prefs.edit().putInt("count",count).apply()}) { Text("−") }
          Button(onClick={count++;prefs.edit().putInt("count",count).apply()},modifier=Modifier.weight(1f).height(50.dp),shape=RoundedCornerShape(16.dp)) {
           Text(if(language=="en") "Count  +1" else if(language=="ar") "تسبيح  +١" else "ذکر گفتم  +۱",fontSize=16.sp,fontWeight=FontWeight.Bold)
          }
          OutlinedButton(onClick={count=0;prefs.edit().putInt("count",0).apply()}) { Icon(Icons.Rounded.Refresh,contentDescription="Reset") }
         }
        }
       }
       Row(Modifier.fillMaxWidth().padding(top=17.dp,bottom=8.dp),verticalAlignment=Alignment.CenterVertically) {
        Text(if(language=="en") "Dhikr library" else if(language=="ar") "مكتبة الأذكار" else "کتابخانه اذکار",fontWeight=FontWeight.Bold,fontSize=17.sp,modifier=Modifier.weight(1f))
        TextButton(onClick={showAdd=true}) { Icon(Icons.Rounded.Add,contentDescription=null);Text(if(language=="en") "Add" else if(language=="ar") "إضافة" else "افزودن") }
       }
       LazyColumn(contentPadding=PaddingValues(bottom=18.dp),verticalArrangement=Arrangement.spacedBy(8.dp)) {
        items(allItems,key={it.id}) { item ->
         Card(modifier=Modifier.fillMaxWidth().clickable {
          selectedId=item.id;count=0;target=item.target
          prefs.edit().putString("selected",selectedId).putInt("count",0).putInt("target",target).apply()
         },colors=CardDefaults.cardColors(containerColor=if(item.id==selectedId) scheme.primary.copy(alpha=.14f) else scheme.surface),shape=RoundedCornerShape(16.dp)) {
          Row(Modifier.fillMaxWidth().padding(14.dp),verticalAlignment=Alignment.CenterVertically) {
           Column(Modifier.weight(1f)) {
            Text(if(language=="en") item.en else item.fa,fontWeight=FontWeight.SemiBold)
            Text(item.arabic,fontSize=15.sp,color=scheme.onSurface.copy(alpha=.65f),maxLines=1)
           }
           if(item.id==selectedId) Icon(Icons.Rounded.Check,contentDescription=null,tint=scheme.primary) else Text(item.target.toString(),color=scheme.onSurface.copy(alpha=.55f),fontSize=12.sp)
          }
         }
        }
       }
      }
     }
     if(showAdd) AddDhikrDialog(language,{showAdd=false}) { item ->
      customItems=customItems+item;selectedId=item.id;count=0;target=item.target
      prefs.edit().putString("selected",selectedId).putInt("count",0).putInt("target",target).apply()
      showAdd=false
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
       Row(horizontalArrangement=Arrangement.spacedBy(6.dp)) {
        listOf(33,100,500).forEach { value -> FilterChip(selected=target==value,onClick={target=value;prefs.edit().putInt("target",target).apply()},label={Text(value.toString())}) }
       }
      }
     },confirmButton={TextButton(onClick={showSettings=false}){Text(if(language=="en") "Done" else if(language=="ar") "تم" else "بستن")}})
    }
   }
  }
 }
}

@Composable
private fun AddDhikrDialog(language:String,onDismiss:()->Unit,onSave:(Dhikr)->Unit) {
 var title by remember { mutableStateOf("") }
 var arabic by remember { mutableStateOf("") }
 var meaning by remember { mutableStateOf("") }
 var targetText by remember { mutableStateOf("100") }
 AlertDialog(onDismissRequest=onDismiss,title={Text(if(language=="en") "Add personal dhikr" else if(language=="ar") "إضافة ذكر" else "افزودن ذکر شخصی")},text={
  Column(verticalArrangement=Arrangement.spacedBy(9.dp)) {
   OutlinedTextField(title,{title=it},label={Text(if(language=="en") "Title" else "عنوان ذکر")},singleLine=true)
   OutlinedTextField(arabic,{arabic=it},label={Text(if(language=="en") "Arabic text" else "متن عربی")})
   OutlinedTextField(meaning,{meaning=it},label={Text(if(language=="en") "Meaning / translation" else "ترجمه")})
   OutlinedTextField(targetText,{targetText=it.filter{c->c.isDigit()}.take(5)},label={Text(if(language=="en") "Target" else "هدف شمارش")},singleLine=true)
  }
 },confirmButton={TextButton(enabled=title.isNotBlank()&&arabic.isNotBlank(),onClick={
  val n=targetText.toIntOrNull()?.coerceAtLeast(1)?:100
  onSave(Dhikr("custom_"+System.currentTimeMillis(),arabic.trim(),title.trim(),title.trim(),meaning.trim(),meaning.trim(),n,true))
 }){Text(if(language=="en") "Save" else "ذخیره")}},dismissButton={TextButton(onClick=onDismiss){Text(if(language=="en") "Cancel" else "انصراف")}})
}
