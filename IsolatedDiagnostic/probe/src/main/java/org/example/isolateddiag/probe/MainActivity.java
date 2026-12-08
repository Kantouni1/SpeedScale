package org.example.isolateddiag.probe;
import android.app.Activity;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.SharedPreferences;
import android.os.Build;
import android.os.Bundle;
import android.widget.*;
import java.util.Locale;
import java.text.SimpleDateFormat;
import java.util.Date;
public final class MainActivity extends Activity {
 private TextView ratioLabel, comparison, result, status, config;
 private SeekBar ratio;
 private EditText speed;
 private CheckBox enabled;
 private SharedPreferences prefs;
 private int percent=25;
 @Override public void onCreate(Bundle b){
   super.onCreate(b);
   prefs=getSharedPreferences("synthetic_only",MODE_PRIVATE);
   percent=Math.max(1,Math.min(100,prefs.getInt("percent",25)));
   LinearLayout l=new LinearLayout(this);l.setOrientation(1);l.setPadding(32,36,32,32);
   TextView t=new TextView(this);t.setTextSize(24);t.setText("独立速度实验室 1.2");l.addView(t);
   TextView d=new TextView(this);d.setText("仅使用手动输入的合成速度。模块检测只读取自有文本标记；不获取 GPS，不修改其他应用。");d.setTextSize(15);l.addView(d);
   status=new TextView(this);status.setTextSize(17);l.addView(status);
   enabled=new CheckBox(this);enabled.setText("启用本地合成比例计算");enabled.setChecked(prefs.getBoolean("enabled",true));l.addView(enabled);
   speed=new EditText(this);speed.setSingleLine(true);speed.setInputType(8194);speed.setHint("合成速度 km/h");speed.setText(prefs.getString("sample","80"));l.addView(speed);
   ratioLabel=new TextView(this);ratioLabel.setTextSize(18);l.addView(ratioLabel);
   ratio=new SeekBar(this);ratio.setMax(99);ratio.setProgress(percent-1);l.addView(ratio);
   comparison=new TextView(this);comparison.setTextSize(26);l.addView(comparison);
   config=new TextView(this);config.setTextSize(14);l.addView(config);
   Button save=new Button(this);save.setText("保存并自检");l.addView(save);
   Button run=new Button(this);run.setText("重新运行自检");l.addView(run);
   Button copy=new Button(this);copy.setText("复制日志");l.addView(copy);
   Button clear=new Button(this);clear.setText("清空日志");l.addView(clear);
   result=new TextView(this);result.setTextSize(15);result.setTextIsSelectable(true);l.addView(result);
   ratio.setOnSeekBarChangeListener(new SeekBar.OnSeekBarChangeListener(){
     public void onProgressChanged(SeekBar v,int p,boolean u){percent=p+1;refresh();}
     public void onStartTrackingTouch(SeekBar v){}
     public void onStopTrackingTouch(SeekBar v){}
   });
   enabled.setOnCheckedChangeListener((v,c)->refresh());
   speed.addTextChangedListener(new android.text.TextWatcher(){
     public void beforeTextChanged(CharSequence s,int st,int c,int a){}
     public void onTextChanged(CharSequence s,int st,int before,int count){refresh();}
     public void afterTextChanged(android.text.Editable e){}
   });
   save.setOnClickListener(v->{try{sample();boolean ok=prefs.edit().putInt("percent",percent).putBoolean("enabled",enabled.isChecked()).putString("sample",speed.getText().toString()).commit();log("本地配置保存："+(ok?"成功":"失败"));test();}catch(Exception e){log("保存失败：输入有效的非负合成速度");}});
   run.setOnClickListener(v->test());
   copy.setOnClickListener(v->{getSystemService(ClipboardManager.class).setPrimaryClip(ClipData.newPlainText("独立速度实验室",result.getText()));Toast.makeText(this,"已复制",Toast.LENGTH_SHORT).show();});
   clear.setOnClickListener(v->{prefs.edit().remove("log").apply();result.setText("");});
   ScrollView s=new ScrollView(this);s.addView(l);setContentView(s);
   refresh();test();
 }
 private double sample(){double x=Double.parseDouble(speed.getText().toString());if(!Double.isFinite(x)||x<0||x>1000)throw new IllegalArgumentException();return x;}
 private double calculate(double x){return enabled.isChecked()?x*percent/100.0:x;}
 private void refresh(){
   ratioLabel.setText("比例："+percent+"%");
   String marker=DiagnosticMarker.label();
   status.setText("独立文本加载检测："+marker+("独立测试模块已加载".equals(marker)?"\n模块检测通过":"\n请检查 LSPosed 模块开关、作用域 org.example.isolateddiag.probe，并强制停止后重新打开本客户端"));
   try{comparison.setText(String.format(Locale.US,"%.2f → %.2f km/h",sample(),calculate(sample())));}catch(Exception e){comparison.setText("请输入 0–1000 km/h 的合成速度");}
   config.setText("已保存：比例 "+prefs.getInt("percent",25)+"% / "+(prefs.getBoolean("enabled",true)?"开启":"关闭")+"；界面改动需保存");
 }
 private void test(){
   refresh();
   log("Android "+Build.VERSION.RELEASE+" / SDK "+Build.VERSION.SDK_INT);
   log("独立文本检测："+DiagnosticMarker.label());
   log("检测目标包名："+getPackageName());
   log("若未检测到，请确认 LSPosed 已启用模块且作用域包含上述包名。");
   log("本地配置：比例="+prefs.getInt("percent",25)+"%；开启="+prefs.getBoolean("enabled",true));
   try{double x=sample();log(String.format(Locale.US,"合成数据：%.2f × %.2f = %.2f km/h",x,enabled.isChecked()?percent/100.0:1.0,calculate(x)));}catch(Exception e){log("无效输入");}
   log("范围：仅本地合成数据与自有文本标记");
 }
 private void log(String msg){
   String old=prefs.getString("log","");
   String next=old+new SimpleDateFormat("MM-dd HH:mm:ss",Locale.US).format(new Date())+"  "+msg+"\n";
   String[] lines=next.split("\n");StringBuilder out=new StringBuilder();for(int i=Math.max(0,lines.length-80);i<lines.length;i++)out.append(lines[i]).append('\n');
   prefs.edit().putString("log",out.toString()).apply();result.setText(out.toString());
 }
}