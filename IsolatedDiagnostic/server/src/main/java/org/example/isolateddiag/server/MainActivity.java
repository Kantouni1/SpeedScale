package org.example.isolateddiag.server;
import android.app.Activity;
import android.os.Bundle;
import android.widget.TextView;
public final class MainActivity extends Activity {
  @Override public void onCreate(Bundle state){
    super.onCreate(state);
    TextView v=new TextView(this);v.setPadding(32,48,32,32);v.setTextSize(18);
    v.setText("独立 IPC 诊断服务端\n\n本应用仅为配套客户端提供固定测试数据。\n不读取 GPS，不修改其他应用，不需要 Root。\n\n请安装同批次的独立诊断客户端，并运行自检。");
    setContentView(v);
  }
}
