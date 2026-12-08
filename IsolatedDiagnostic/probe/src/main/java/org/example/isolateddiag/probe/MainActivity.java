package org.example.isolateddiag.probe;
import android.app.Activity;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.os.Build;
import android.os.Bundle;
import android.widget.*;
public final class MainActivity extends Activity {
 private TextView result;
 @Override public void onCreate(Bundle b){
   super.onCreate(b);
   LinearLayout l=new LinearLayout(this);l.setOrientation(1);l.setPadding(32,48,32,32);
   TextView t=new TextView(this);t.setTextSize(24);t.setText("独立 LSPosed 加载检测");l.addView(t);
   TextView d=new TextView(this);d.setText("仅检测本独立客户端的自有文本方法。不访问位置，不修改其他应用，不涉及跨应用身份权限。启用模块后重新启动本客户端。");d.setTextSize(16);l.addView(d);
   Button run=new Button(this);run.setText("运行自检");l.addView(run);
   Button copy=new Button(this);copy.setText("复制日志");l.addView(copy);
   result=new TextView(this);result.setTextSize(16);result.setTextIsSelectable(true);l.addView(result);
   run.setOnClickListener(v->test());
   copy.setOnClickListener(v->{getSystemService(ClipboardManager.class).setPrimaryClip(ClipData.newPlainText("独立加载检测",result.getText()));Toast.makeText(this,"已复制",Toast.LENGTH_SHORT).show();});
   ScrollView s=new ScrollView(this);s.addView(l);setContentView(s);test();
 }
 private void test(){
   String label=DiagnosticMarker.label();
   result.setText("Android "+Build.VERSION.RELEASE+" / SDK "+Build.VERSION.SDK_INT+"\n独立客户端："+getPackageName()+"\n文本检测："+label+"\n结论："+("独立测试模块已加载".equals(label)?"测试模块加载通过":"未检测到测试标记")+"\n范围：仅独立客户端，不验证第三方应用兼容性。");
 }
}