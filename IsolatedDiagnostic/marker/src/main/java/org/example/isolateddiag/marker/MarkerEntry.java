package org.example.isolateddiag.marker;
import de.robv.android.xposed.IXposedHookLoadPackage;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;
public final class MarkerEntry implements IXposedHookLoadPackage {
 private static final String OWN_TEST = "org.example.isolateddiag.probe";
 @Override public void handleLoadPackage(XC_LoadPackage.LoadPackageParam p) {
   if (!OWN_TEST.equals(p.packageName) || !OWN_TEST.equals(p.processName)) return;
   XposedBridge.log("IsolatedMarker: target process reached: "+p.packageName+" / "+p.processName);
   try {
     XposedHelpers.findAndHookMethod("org.example.isolateddiag.probe.DiagnosticMarker",p.classLoader,"label",new XC_MethodHook(){
       @Override protected void afterHookedMethod(MethodHookParam m) {
         m.setResult("独立测试模块已加载");
       }
     });
     XposedBridge.log("IsolatedMarker: installed own-test marker");
   } catch(Throwable e) {
     XposedBridge.log("IsolatedMarker: own-test marker failed: "+e.getClass().getSimpleName());
   }
 }
}