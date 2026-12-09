package ir.noorzekr.app
import org.junit.Assert.assertTrue
import org.junit.Test
class DhikrCatalogTest {
 @Test fun libraryIsNotEmpty(){ assertTrue(DhikrCatalog.defaults.isNotEmpty()) }
 @Test fun everyEntryHasArabicAndPositiveTarget(){ DhikrCatalog.defaults.forEach { assertTrue(it.arabic.isNotBlank()); assertTrue(it.target>0) } }
 @Test fun idsAreUnique(){ assertTrue(DhikrCatalog.defaults.map{it.id}.distinct().size==DhikrCatalog.defaults.size) }
}
