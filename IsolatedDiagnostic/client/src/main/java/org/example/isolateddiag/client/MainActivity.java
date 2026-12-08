package org.example.isolateddiag.client;
import android.app.Activity;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.net.Uri;
import android.os.Bundle;
import android.widget.*;
import android.os.Build;
import java.util.Locale;
public final class MainActivity extends Activity {
 private TextView output;
 @Override public void onCreate(Bundle state){
  super.onCreate(state);
  LinearLayout layout=new LinearLayout(this);layout.setOrientation(1);layout.setPadding(32,48,32,32);
  TextView title=new TextView(this);title.setTextSize(24);title.setText("独立 IPC 诊断");layout.addView(title);
  TextView desc=new TextView(this);desc.setText("仅检查两个独立测试应用之间的正常身份校验与固定数值传输。不接触第三方应用，也不读取定位。");desc.setTextSize(16);layout.addView(desc);
  Button run=new Button(this);run.setText("运行全部自检");layout.addView(run);
  Button copy=new Button(this);copy.setText("复制诊断日志");layout.addView(copy);
  output=new TextView(this);output.setTextSize(16);output.setTextIsSelectable(true);layout.addView(output);
  run.setOnClickListener(v->test());
  copy.setOnClickListener(v->{getSystemService(ClipboardManager.class).setPrimaryClip(ClipData.newPlainText("独立诊断",output.getText()));Toast.makeText(this,"已复制",Toast.LENGTH_SHORT).show();});
  ScrollView scroll=new ScrollView(this);scroll.addView(layout);setContentView(scroll);test();
 }
 private Bundle request(String declared){
   Bundle b=new Bundle();b.putString("declared",declared);
   return getContentResolver().call(Uri.parse("content://org.example.isolateddiag.server.test"),"test",null,b);
 }
 private void test(){
   StringBuilder s=new StringBuilder("Android "+Build.VERSION.RELEASE+" / SDK "+Build.VERSION.SDK_INT+"\n");
   try{
     Bundle b=request(getPackageName());
     boolean pass=b!=null&&"allowed".equals(b.getString("status"))&&b.getInt("number")==12345&&b.getInt("callerUid")==android.os.Process.myUid()&&b.getInt("serverUid")!=b.getInt("callerUid");
     s.append("正常身份与固定数据传输：").append(pass?"通过":"失败").append("\n");
   }catch(Exception e){s.append("正常请求异常：").append(e.getClass().getSimpleName()).append("\n");}
   try{
     Bundle b=request("org.example.isolateddiag.invalid");
     s.append("错误身份拒绝：").append(b!=null&&"rejected".equals(b.getString("status"))?"通过":"失败").append("\n");
   }catch(SecurityException e){s.append("错误身份拒绝：通过（权限拒绝）\n");}catch(Exception e){s.append("拒绝测试异常：").append(e.getClass().getSimpleName()).append("\n");}
   s.append(String.format(Locale.US,"独立合成数值计算：80 × 25%% = %.1f\n",80.0*0.25));
   s.append("范围：仅独立应用 IPC；不验证 LSPosed 或第三方 App 的运行行为。");
   output.setText(s.toString());
 }
}
